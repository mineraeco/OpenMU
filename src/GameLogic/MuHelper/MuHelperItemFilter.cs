// <copyright file="MuHelperItemFilter.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.MuHelper;

using System.Globalization;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.Interfaces;

/// <summary>A named MU Helper drop filter with optional item properties.</summary>
public sealed class MuHelperItemFilter
{
    // The wire item for these three event rewards is the same Box of Luck; its level selects the name.
    private static readonly IReadOnlyDictionary<byte, LocalizedString> EventBoxNames = new Dictionary<byte, LocalizedString>
    {
        [3] = PlayerMessage.ResourceManager.GetLocalizedString("EventBoxHeartOfLove"),
        [5] = PlayerMessage.ResourceManager.GetLocalizedString("EventBoxSilverMedal"),
        [6] = PlayerMessage.ResourceManager.GetLocalizedString("EventBoxGoldMedal"),
    };

    // The Sign of Lord is the Rena at this level; its definition only knows the name of the Rena.
    private const byte SignOfLordLevel = 3;

    private static readonly LocalizedString SignOfLordName = PlayerMessage.ResourceManager.GetLocalizedString("SignOfLord");

    private readonly string _name;
    private readonly bool _luck;
    private readonly bool _skill;
    private readonly bool _excellent;
    private readonly bool _ancient;
    private readonly int _level;
    private readonly int _option = -1;

    /// <summary>Initializes a new instance of the <see cref="MuHelperItemFilter"/> class.</summary>
    /// <param name="entry">A name substring and optional +Luck, +Skill, +Exc, +Anc, +Opt or enhancement.</param>
    public MuHelperItemFilter(string entry)
    {
        var words = entry.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries);
        var name = new List<string>();
        for (var i = 0; i < words.Length; i++)
        {
            var word = words[i].ToLowerInvariant();
            switch (word)
            {
                case "+luck": this._luck = true; break;
                case "+skill": this._skill = true; break;
                case "+exc" or "+excellent": this._excellent = true; break;
                case "+anc" or "+ancient": this._ancient = true; break;
                case "+opt":
                    this._option = i + 1 < words.Length && IsNumber(words[i + 1]) ? ReadMinimum(words[++i]) : 0;
                    break;
                default:
                    if (word.StartsWith("+opt", StringComparison.Ordinal) && IsNumber(word[4..]))
                    {
                        this._option = ReadMinimum(word[4..]);
                    }
                    else if (word.StartsWith('+') && IsNumber(word[1..]))
                    {
                        this._level = ReadMinimum(word[1..]);
                    }
                    else
                    {
                        name.Add(words[i]);
                    }

                    break;
            }
        }

        this._name = string.Join(' ', name);
    }

    /// <summary>Checks the name and every requested property of the drop.</summary>
    /// <param name="item">The item on the ground.</param>
    /// <param name="culture">The player's language.</param>
    /// <returns>Whether to collect the item.</returns>
    public bool Matches(Item item, CultureInfo culture)
    {
        return MatchesName(item, culture, this._name)
               && item.Level >= this._level
               && (!this._skill || item.HasSkill)
               && (!this._luck || item.ItemOptions.Any(o => o.ItemOption?.OptionType == ItemOptionTypes.Luck))
               && (!this._excellent || item.ItemOptions.Any(o => o.ItemOption?.OptionType == ItemOptionTypes.Excellent))
               && (!this._ancient || item.ItemSetGroups.Any(g => g.AncientSetDiscriminator != 0))
               && (this._option < 0 || item.ItemOptions.Any(o => o.ItemOption?.OptionType == ItemOptionTypes.Option && o.Level > 0 && o.Level * 4 >= this._option));
    }

    /// <summary>Checks the actual event variant or the item's configured name for a saved extra-item entry.</summary>
    /// <param name="item">The actual drop.</param>
    /// <param name="culture">The player language.</param>
    /// <param name="filter">The saved name or substring.</param>
    /// <returns>Whether the item matches this name.</returns>
    internal static bool MatchesName(Item item, CultureInfo culture, string filter)
    {
        if (item.Definition is not { } definition)
        {
            return false;
        }

        if (definition.Group == ItemConstants.BoxOfLuck.Group && definition.Number == ItemConstants.BoxOfLuck.Number
            && EventBoxNames.TryGetValue(item.Level, out var variant))
        {
            if (filter.Equals("Hear of Love", StringComparison.OrdinalIgnoreCase))
            {
                filter = "Heart of Love";
            }

            return variant.ValueInNeutralLanguage.Contains(filter, StringComparison.OrdinalIgnoreCase)
                   || variant.GetTranslations().Any(pair => pair.Value.Contains(filter, StringComparison.OrdinalIgnoreCase));
        }

        if (definition is { Group: 14, Number: 21 } && item.Level == SignOfLordLevel
            && SignOfLordName.ValueInNeutralLanguage.Contains(filter, StringComparison.OrdinalIgnoreCase))
        {
            return true;
        }

        return definition.Name.ValueInNeutralLanguage.Contains(filter, StringComparison.OrdinalIgnoreCase)
               || definition.Name.GetTranslation(culture)?.Contains(filter, StringComparison.OrdinalIgnoreCase) == true;
    }

    private static bool IsNumber(string text) => text.Length > 0 && text.All(char.IsAsciiDigit);

    private static int ReadMinimum(string text)
        => int.TryParse(text, NumberStyles.None, CultureInfo.InvariantCulture, out var value) ? value : int.MaxValue;
}
