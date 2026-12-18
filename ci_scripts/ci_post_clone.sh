#!/bin/sh

# Xcode Cloud Post-Clone Script
# Bu script Xcode Cloud build sırasında çalışır

echo "🔧 Post-clone script başlatılıyor..."

# Hata durumunda devam et (set -e kaldırıldı)
set +e

# Swift Package Manager cache'ini temizle
echo "📦 SPM cache temizleniyor..."
rm -rf ~/Library/Developer/Xcode/DerivedData || true
rm -rf .build || true

# Xcode version kontrolü
echo "� Xcode version:"
xcodebuild -version || echo "⚠️ xcodebuild bulunamadı"

# Workspace var mı kontrol et
if [ -f "MagicPaper.xcworkspace" ]; then
    echo "📦 Workspace bulundu, workspace kullanılıyor..."
    WORKSPACE_ARG="-workspace MagicPaper.xcworkspace"
else
    echo "📦 Project kullanılıyor..."
    WORKSPACE_ARG="-project MagicPaper.xcodeproj"
fi

# ONNX Runtime xcframework'ü (EMA anlatıcısı): git'te yok, çözümlemeden önce indirilir.
echo "📦 ONNX Runtime indiriliyor..."
bash "$CI_PRIMARY_REPOSITORY_PATH/Scripts/fetch_onnxruntime.sh" || bash "$(dirname "$0")/../Scripts/fetch_onnxruntime.sh"

# Package dependencies'i resolve et
echo "📦 Package dependencies resolve ediliyor (retry ile)..."
RETRY_COUNT=0
MAX_RETRIES=3

while [ $RETRY_COUNT -lt $MAX_RETRIES ]; do
    echo "🔄 Deneme $((RETRY_COUNT + 1))/$MAX_RETRIES..."
    
    if xcodebuild -resolvePackageDependencies $WORKSPACE_ARG -scheme MagicPaper; then
        echo "✅ Package dependencies başarıyla resolve edildi"
        break
    else
        RETRY_COUNT=$((RETRY_COUNT + 1))
        if [ $RETRY_COUNT -lt $MAX_RETRIES ]; then
            echo "⚠️ Başarısız, 30 saniye bekleniyor..."
            sleep 30
        else
            echo "⚠️ Package resolve başarısız oldu, devam ediliyor..."
        fi
    fi
done

# Gizli dosyalar (Xcode Cloud için). 1 Aralık 2026 düzeltmesi: Xcode Cloud
# betikleri ci_scripts/ içinden çalıştırır; eskiden Secrets.xcconfig oraya
# yazılıyordu, proje ise MagicPaper/Secrets.xcconfig ile
# MagicPaper/GoogleService-Info.plist'i okur. İkisi de eksik kalınca derleme
# GoogleService-Info.plist yüzünden düşer, Google ile giriş URL şeması boş kalır.
#
# Xcode Cloud ortam değişkenleri (gizli işaretli):
#   GOOGLE_SERVICE_INFO_PLIST_BASE64  base64 ile kodlanmış GoogleService-Info.plist
#                                     (Mac'te: base64 -i GoogleService-Info.plist | pbcopy)
#   REVENUECAT_API_KEY                RevenueCat public key (appl_ ile başlar)
#   GOOGLE_REVERSED_CLIENT_ID         isteğe bağlı; yoksa plist'teki REVERSED_CLIENT_ID
# Değerler hiçbir zaman log'a yazılmaz; yalnızca hangilerinin bulunduğu.
REPO="${CI_PRIMARY_REPOSITORY_PATH:-$(cd "$(dirname "$0")/.." && pwd)}"
PLIST="$REPO/MagicPaper/GoogleService-Info.plist"
SECRETS="$REPO/MagicPaper/Secrets.xcconfig"

if [ -n "$GOOGLE_SERVICE_INFO_PLIST_BASE64" ]; then
    printf '%s' "$GOOGLE_SERVICE_INFO_PLIST_BASE64" | base64 -D > "$PLIST" 2>/dev/null \
        || printf '%s' "$GOOGLE_SERVICE_INFO_PLIST_BASE64" | base64 --decode > "$PLIST"
    echo "✅ GoogleService-Info.plist yazıldı"
elif [ -f "$PLIST" ]; then
    echo "✅ GoogleService-Info.plist zaten var"
else
    # Firebase'siz bir Release hesap ve senkron olmadan çıkar: derleme durur.
    echo "❌ GOOGLE_SERVICE_INFO_PLIST_BASE64 yok; Firebase'siz derleme yapılmaz"
    exit 1
fi

# Never ship an OAuth URL scheme that disagrees with the Firebase configuration.
EXPECTED_REVERSED_CLIENT_ID=$(/usr/libexec/PlistBuddy -c "Print :REVERSED_CLIENT_ID" "$PLIST" 2>/dev/null)
FIREBASE_BUNDLE_ID=$(/usr/libexec/PlistBuddy -c "Print :BUNDLE_ID" "$PLIST" 2>/dev/null)
FIREBASE_CLIENT_ID=$(/usr/libexec/PlistBuddy -c "Print :CLIENT_ID" "$PLIST" 2>/dev/null)
if [ -z "$EXPECTED_REVERSED_CLIENT_ID" ] || [ -z "$FIREBASE_CLIENT_ID" ] || [ "$FIREBASE_BUNDLE_ID" != "com.batu.magicpaper.v1" ]; then
    echo "❌ Firebase OAuth yapılandırması eksik veya uygulama kimliğiyle uyumsuz"
    exit 1
fi
if [ -z "$GOOGLE_REVERSED_CLIENT_ID" ]; then
    GOOGLE_REVERSED_CLIENT_ID="$EXPECTED_REVERSED_CLIENT_ID"
elif [ "$GOOGLE_REVERSED_CLIENT_ID" != "$EXPECTED_REVERSED_CLIENT_ID" ]; then
    echo "❌ Google OAuth URL şeması Firebase yapılandırmasıyla uyumsuz"
    exit 1
fi

echo "🔐 Secrets.xcconfig oluşturuluyor..."
# Release yalnızca RevenueCat ve Google giriş anahtarlarını taşır; FAL yalnızca
# yerel Debug içindir ve burada bilerek boş bırakılır.
printf 'FAL_API_KEY =\n' > "$SECRETS"
for KEY_NAME in REVENUECAT_API_KEY GOOGLE_REVERSED_CLIENT_ID; do
    eval "KEY_VALUE=\${$KEY_NAME}"
    printf '%s = %s\n' "$KEY_NAME" "$KEY_VALUE" >> "$SECRETS"
    if [ -n "$KEY_VALUE" ]; then
        echo "✅ $KEY_NAME bulundu"
    else
        echo "⚠️ $KEY_NAME bulunamadı"
    fi
done
unset KEY_VALUE

echo "✅ Post-clone script tamamlandı!"
exit 0
