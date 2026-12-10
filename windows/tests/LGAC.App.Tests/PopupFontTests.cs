using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

namespace LGAC.App.Tests;

[TestClass]
public sealed class PopupFontTests
{
    [STATestMethod]
    public void ContextMenuFontComesFromItsStyleNotFromTheControlThatOpensIt()
    {
        var styles = LoadStyles();
        var menu = new ContextMenu { Style = (Style)styles[typeof(ContextMenu)] };

        AssertFontComesFromTheStyle(styles, menu);
    }

    [STATestMethod]
    public void ToolTipFontComesFromItsStyleNotFromTheControlItDescribes()
    {
        var styles = LoadStyles();
        var toolTip = new ToolTip { Style = (Style)styles[typeof(ToolTip)] };

        AssertFontComesFromTheStyle(styles, toolTip);
    }

    private static void AssertFontComesFromTheStyle(ResourceDictionary styles, Control popup)
    {
        var glyphFont = (FontFamily)styles["GlyphFont"];
        var source = DependencyPropertyHelper.GetValueSource(popup, Control.FontFamilyProperty);

        Assert.AreEqual(BaseValueSource.Style, source.BaseValueSource);
        Assert.AreNotEqual(glyphFont.Source, popup.FontFamily.Source);
    }

    private static ResourceDictionary LoadStyles()
    {
        var uri = new Uri("/LGAC.App;component/Theme/Styles.xaml", UriKind.Relative);
        return (ResourceDictionary)System.Windows.Application.LoadComponent(uri);
    }
}
