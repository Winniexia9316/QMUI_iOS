/**
 * Tencent is pleased to support the open source community by making QMUI_iOS available.
 * Copyright (C) 2016-2021 THL A29 Limited, a Tencent company. All rights reserved.
 * Licensed under the MIT License (the "License"); you may not use this file except in compliance with the License. You may obtain a copy of the License at
 * http://opensource.org/licenses/MIT
 * Unless required by applicable law or agreed to in writing, software distributed under the License is distributed on an "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied. See the License for the specific language governing permissions and limitations under the License.
 */
//
//  NSMethodSignature+QMUI.m
//  QMUIKit
//
//  Created by MoLice on 2019/A/28.
//

#import "NSMethodSignature+QMUI.h"
#import <objc/runtime.h>
#include <string.h>

@implementation NSMethodSignature (QMUI)

+ (NSMethodSignature *)qmui_avoidExceptionSignature {
    // https://github.com/facebookarchive/AsyncDisplayKit/pull/1562
    // Unfortunately, in order to get this object to work properly, the use of a method which creates an NSMethodSignature
    // from a C string. -methodSignatureForSelector is called when a compiled definition for the selector cannot be found.
    // This is the place where we have to create our own dud NSMethodSignature. This is necessary because if this method
    // returns nil, a selector not found exception is raised. The string argument to -signatureWithObjCTypes: outlines
    // the return type and arguments to the message. To return a dud NSMethodSignature, pretty much any signature will
    // suffice. Since the -forwardInvocation call will do nothing if the delegate does not respond to the selector,
    // the dud NSMethodSignature simply gets us around the exception.
    return [NSMethodSignature signatureWithObjCTypes:"@^v^c"];
}

- (NSString *)qmui_typeString {
    return [NSString stringWithUTF8String:self.qmui_typeEncoding];
}

- (const char *)qmui_typeEncoding {
    // Keep the bytes alive with the signature, even across autorelease pools.
    @synchronized (self) {
        NSData *cached = objc_getAssociatedObject(self, _cmd);
        if (cached) return cached.bytes;

        const char *returnType = self.methodReturnType;
        NSMutableData *types = [NSMutableData dataWithBytes:returnType length:strlen(returnType)];
        // The argument list already includes self and _cmd.
        for (NSUInteger index = 0; index < self.numberOfArguments; index++) {
            const char *argument = [self getArgumentTypeAtIndex:index];
            [types appendBytes:argument length:strlen(argument)];
        }
        [types appendBytes:"" length:1];
        objc_setAssociatedObject(self, _cmd, types, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        return types.bytes;
    }
}

@end
