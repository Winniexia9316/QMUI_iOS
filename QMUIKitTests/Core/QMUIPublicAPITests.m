#import <XCTest/XCTest.h>
#import <Photos/Photos.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import <QMUIKit/QMUIKit.h>

@interface QMUIAsset (ResourceTests)
+ (UIImageOrientation)imageOrientationForPropertyOrientation:(CGImagePropertyOrientation)orientation;
+ (BOOL)isGIFWithPhotoResources:(NSArray<PHAssetResource *> *)resources;
@end

// Only supply metadata. Tests must never query the user's photo library.
@interface QMUITestPhotoResource : NSObject
@property(nonatomic, assign) PHAssetResourceType type;
@property(nonatomic, strong) UTType *contentType;
@end

@implementation QMUITestPhotoResource
- (NSString *)uniformTypeIdentifier {
    return self.contentType.identifier;
}
@end

@interface QMUITestLandscapeController : UIViewController
@end

@implementation QMUITestLandscapeController
- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    return UIInterfaceOrientationMaskLandscape;
}
@end

@interface QMUIPublicAPITests : XCTestCase
@end

@implementation QMUIPublicAPITests

- (void)testSignatureTypesRoundTrip {
    for (NSString *types in @[@"v16@0:8", @"@24@0:8@16", @"q@:q@?", @"{Pair=ii}@:^d[3i]"]) {
        NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:types.UTF8String];
        const char *encoding;
        @autoreleasepool {
            encoding = signature.qmui_typeEncoding;
            XCTAssertEqualObjects(signature.qmui_typeString, [NSString stringWithUTF8String:encoding]);
        }
        NSMethodSignature *decoded = [NSMethodSignature signatureWithObjCTypes:encoding];
        XCTAssertEqual(strcmp(signature.methodReturnType, decoded.methodReturnType), 0);
        XCTAssertEqual(signature.numberOfArguments, decoded.numberOfArguments);
        for (NSUInteger index = 0; index < signature.numberOfArguments; index++) {
            XCTAssertEqual(strcmp([signature getArgumentTypeAtIndex:index], [decoded getArgumentTypeAtIndex:index]), 0);
        }
    }
}

- (void)testPhotoOrientationMapping {
    // EXIF codes 1...8 in the order specified by Image I/O.
    UIImageOrientation expected[] = {
        UIImageOrientationUp, UIImageOrientationUpMirrored,
        UIImageOrientationDown, UIImageOrientationDownMirrored,
        UIImageOrientationLeftMirrored, UIImageOrientationRight,
        UIImageOrientationRightMirrored, UIImageOrientationLeft
    };
    for (int code = 1; code <= 8; code++) {
        XCTAssertEqual([QMUIAsset imageOrientationForPropertyOrientation:(CGImagePropertyOrientation)code], expected[code - 1]);
    }
}

- (void)testCurrentPhotoDeterminesGIFType {
    QMUITestPhotoResource *photo = [QMUITestPhotoResource new];
    photo.type = PHAssetResourceTypePhoto;
    photo.contentType = UTTypeGIF;
    QMUITestPhotoResource *edited = [QMUITestPhotoResource new];
    edited.type = PHAssetResourceTypeFullSizePhoto;
    edited.contentType = UTTypeJPEG;
    XCTAssertTrue([QMUIAsset isGIFWithPhotoResources:@[(id)photo]]);
    XCTAssertFalse(([QMUIAsset isGIFWithPhotoResources:(id)@[photo, edited]]));
    XCTAssertFalse(([QMUIAsset isGIFWithPhotoResources:(id)@[edited, photo]]));
    photo.type = PHAssetResourceTypePairedVideo;
    XCTAssertFalse([QMUIAsset isGIFWithPhotoResources:@[(id)photo]]);
    XCTAssertFalse([QMUIAsset isGIFWithPhotoResources:@[]]);
}

- (void)testTabBarUsesChildOrientation {
    QMUITabBarViewController *tabs = [QMUITabBarViewController new];
    tabs.viewControllers = @[[QMUITestLandscapeController new]];
    XCTAssertEqual(tabs.supportedInterfaceOrientations, UIInterfaceOrientationMaskLandscape);
}

- (void)testKeyboardAppearanceOnPublicInputs {
    for (UIView<UITextInputTraits> *input in @[[UITextField new], [UITextView new], [UISearchTextField new], [UISearchBar new]]) {
        input.qmui_keyboardAppearance = UIKeyboardAppearanceDark;
        XCTAssertEqual(input.keyboardAppearance, UIKeyboardAppearanceDark);
        input.qmui_keyboardAppearance = UIKeyboardAppearanceLight;
        XCTAssertEqual(input.keyboardAppearance, UIKeyboardAppearanceLight);
    }
}

@end
