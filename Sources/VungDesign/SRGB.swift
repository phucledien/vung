#if canImport(Darwin)
import Darwin
#else
import Glibc
#endif

func srgbPower(_ value: Double) -> Double {
    pow(value, 2.4)
}
