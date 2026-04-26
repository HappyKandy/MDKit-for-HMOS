import deviceInfo from '@ohos.deviceInfo';
import { RuntimeDeviceType } from '../models/device-file-access-models';

export function resolveRuntimeDeviceType(): RuntimeDeviceType {
  const rawType = deviceInfo.deviceType;
  switch (rawType) {
    case RuntimeDeviceType.TABLET:
      return RuntimeDeviceType.TABLET;
    case RuntimeDeviceType.TWO_IN_ONE:
      return RuntimeDeviceType.TWO_IN_ONE;
    case RuntimeDeviceType.PHONE:
    default:
      return RuntimeDeviceType.PHONE;
  }
}

export function isMobileSandboxedDevice(deviceType: RuntimeDeviceType): boolean {
  return deviceType !== RuntimeDeviceType.TWO_IN_ONE;
}
