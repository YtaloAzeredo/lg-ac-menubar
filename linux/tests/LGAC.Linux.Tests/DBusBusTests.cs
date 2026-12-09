using LGAC.Linux.Platform;

namespace LGAC.Linux.Tests;

[TestClass]
public sealed class DBusBusTests
{
    [TestMethod]
    public void SessionAddressIsNullWhenResolvingThrows()
    {
        var address = DBusBus.SessionAddress(
            () => throw new FileNotFoundException("Could not find file '/var/lib/dbus/machine-id'."));

        Assert.IsNull(address);
    }

    [TestMethod]
    public void SessionAddressPassesTheResolvedValueThrough()
    {
        Assert.AreEqual("unix:path=/run/user/1000/bus", DBusBus.SessionAddress(() => "unix:path=/run/user/1000/bus"));
        Assert.IsNull(DBusBus.SessionAddress(() => null));
    }

    [TestMethod]
    public void SystemAddressIsNullWhenResolvingThrows()
    {
        var address = DBusBus.SystemAddress(() => throw new InvalidOperationException("sem barramento"));

        Assert.IsNull(address);
    }

    [TestMethod]
    public void SystemAddressPassesTheResolvedValueThrough()
    {
        Assert.AreEqual(
            "unix:path=/var/run/dbus/system_bus_socket",
            DBusBus.SystemAddress(() => "unix:path=/var/run/dbus/system_bus_socket"));
    }

    [TestMethod]
    public void DefaultResolversNeverThrow()
    {
        _ = DBusBus.SessionAddress();
        _ = DBusBus.SystemAddress();
    }
}
