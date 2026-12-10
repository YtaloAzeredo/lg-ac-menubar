using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

namespace LGAC.App.Tests;

[TestClass]
public sealed class PopupFontTests
{
    [STATestMethod]
    public void ContextMenuOpenedFromAnIconButtonDoesNotUseTheGlyphFont()
    {
        var styles = LoadStyles();
        var menu = new ContextMenu { Style = (Style)styles[typeof(ContextMenu)] };

        AssertDoesNotInheritTheGlyphFont(styles, menu);
    }

    [STATestMethod]
    public void ToolTipOfAnIconButtonDoesNotUseTheGlyphFont()
    {
        var styles = LoadStyles();
        var toolTip = new ToolTip { Style = (Style)styles[typeof(ToolTip)] };

        AssertDoesNotInheritTheGlyphFont(styles, toolTip);
    }

    private static void AssertDoesNotInheritTheGlyphFont(ResourceDictionary styles, Control popup)
    {
        var glyphFont = (FontFamily)styles["GlyphFont"];
        var button = new Button { Style = (Style)styles["IconButton"], Content = popup };

        Assert.AreEqual(glyphFont.Source, button.FontFamily.Source);
        Assert.AreNotEqual(glyphFont.Source, popup.FontFamily.Source);
    }

    private static ResourceDictionary LoadStyles()
    {
        var uri = new Uri("/LGAC.App;component/Theme/Styles.xaml", UriKind.Relative);
        return (ResourceDictionary)System.Windows.Application.LoadComponent(uri);
    }
}
