// <copyright file="ItemPickupHandlerTests.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Tests.Offline;

using System.Globalization;
using Moq;
using MUnique.OpenMU.AttributeSystem;
using MUnique.OpenMU.DataModel.Configuration.Items;
using MUnique.OpenMU.DataModel.Entities;
using MUnique.OpenMU.GameLogic;
using MUnique.OpenMU.GameLogic.Attributes;
using MUnique.OpenMU.GameLogic.MuHelper;
using MUnique.OpenMU.GameLogic.Offline;
using MUnique.OpenMU.GameServer.RemoteView.MuHelper;
using MUnique.OpenMU.Pathfinding;

/// <summary>
/// Tests for <see cref="ItemPickupHandler"/>.
/// </summary>
[TestFixture]
public class ItemPickupHandlerTests
{
    private IGameContext _gameContext = null!;

    /// <summary>
    /// Sets up a fresh game context before each test.
    /// </summary>
    [SetUp]
    public void SetUp()
    {
        this._gameContext = GameContextTestHelper.CreateGameContext();
    }

    /// <summary>
    /// Tests that pickup does nothing when all pickup options are disabled.
    /// </summary>
    [Test]
    public async ValueTask DoesNothingWhenAllDisabledAsync()
    {
        // Arrange
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var config = new MuHelperSettings
        {
            PickAllItems = false,
            PickJewel = false,
            PickAncient = false,
            PickZen = false,
            PickExcellent = false,
        };

        var handler = new ItemPickupHandler(player, config);

        // Act
        await handler.PickupItemsAsync().ConfigureAwait(false);
    }

    /// <summary>
    /// Tests that pickup does nothing when config is null.
    /// </summary>
    [Test]
    public async ValueTask DoesNothingWhenConfigNullAsync()
    {
        // Arrange
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var handler = new ItemPickupHandler(player, null);

        // Act
        await handler.PickupItemsAsync().ConfigureAwait(false);
    }

    /// <summary>
    /// Tests that a wanted drop out of pickup reach (but within the obtain range) is not requested from
    /// where the player stands - the server refuses it - but walked to instead.
    /// </summary>
    [Test]
    public async ValueTask WalksToDropOutOfPickupReachAsync()
    {
        // Arrange
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var map = player.CurrentMap!;
        var config = new MuHelperSettings
        {
            PickAllItems = true,
            ObtainRange = 6,
        };

        var handler = new ItemPickupHandler(player, config, new MovementHandler(player, config));
        var dropPosition = new Point((byte)(player.Position.X + 5), player.Position.Y);
        var drop = new DroppedItem(this.CreateItem(14, 13), dropPosition, map, player);
        await map.AddAsync(drop).ConfigureAwait(false);

        // Act
        await handler.PickupItemsAsync().ConfigureAwait(false);

        // Assert
        Assert.That(map.GetObject(drop.Id), Is.Not.Null, "The drop is out of reach and must stay on the ground for now");
        Assert.That(player.IsWalking, Is.True, "The player should walk to the drop");
    }

    /// <summary>
    /// Tests that a drop which stays on the ground after a pick up request is ignored for a while, so the
    /// player doesn't request it again on every tick. Even when it could be taken now, it's left alone.
    /// </summary>
    [Test]
    public async ValueTask IgnoresDropWhichCouldNotBePickedUpAsync()
    {
        // Arrange
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var map = player.CurrentMap!;
        var config = new MuHelperSettings
        {
            PickAllItems = true,
            ObtainRange = 6,
        };

        var handler = new ItemPickupHandler(player, config);
        var item = this.CreateItem(14, 13);
        item.Definition!.IsQuestItem = true; // refused: the player has no quest which requires it
        var drop = new DroppedItem(item, player.Position, map, player);
        await map.AddAsync(drop).ConfigureAwait(false);

        // Act
        await handler.PickupItemsAsync().ConfigureAwait(false);
        Assert.That(map.GetObject(drop.Id), Is.Not.Null, "The quest item can't be picked up without the quest");
        item.Definition.IsQuestItem = false;
        await handler.PickupItemsAsync().ConfigureAwait(false);

        // Assert
        Assert.That(map.GetObject(drop.Id), Is.Not.Null, "The refused drop must not be requested again right away");
    }

    /// <summary>
    /// Tests that money is only walked to when the player could take it: a player who is refused the
    /// money because of the money limit leaves it alone, instead of walking to it again and again.
    /// </summary>
    /// <param name="playerMoney">The money of the player.</param>
    /// <param name="dropAmount">The money on the ground.</param>
    /// <param name="clampMoneyOnPickup">Whether a pick up which exceeds the limit adds the rest up to it.</param>
    /// <returns><c>True</c>, if the player walks to the money.</returns>
    [TestCase(0, 200, false, ExpectedResult = true)]
    [TestCase(800, 200, false, ExpectedResult = true)]
    [TestCase(900, 200, false, ExpectedResult = false)]
    [TestCase(900, 200, true, ExpectedResult = true)]
    [TestCase(1000, 200, true, ExpectedResult = false)]
    public async ValueTask<bool> WalksToMoneyOnlyWhenItCanBeTakenAsync(int playerMoney, int dropAmount, bool clampMoneyOnPickup)
    {
        // Arrange
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var map = player.CurrentMap!;
        this._gameContext.Configuration.MaximumInventoryMoney = 1000;
        this._gameContext.Configuration.ClampMoneyOnPickup = clampMoneyOnPickup;
        player.Money = playerMoney;

        // The test game context has no global money rate, so without it the player would get nothing.
        player.Attributes!.AddElement(new SimpleElement(1, AggregateType.AddRaw), Stats.MoneyAmountRate);
        Assert.That(player.Attributes[Stats.MoneyAmountRate], Is.EqualTo(1), "test setup: the money rate was not applied");
        var config = new MuHelperSettings
        {
            PickAllItems = true,
            ObtainRange = 6,
        };

        var handler = new ItemPickupHandler(player, config, new MovementHandler(player, config));
        var dropPosition = new Point((byte)(player.Position.X + 5), player.Position.Y);
        var drop = new DroppedMoney((uint)dropAmount, dropPosition, map);
        await map.AddAsync(drop).ConfigureAwait(false);

        // Act
        await handler.PickupItemsAsync().ConfigureAwait(false);

        // Assert
        return player.IsWalking;
    }

    /// <summary>
    /// Tests that picking up a stackable drop which doesn't fit completely on the incomplete stack of the
    /// inventory fills that stack and keeps the rest as an own item.
    /// </summary>
    [Test]
    public async ValueTask PickupFillsIncompleteStackAndKeepsRestAsync()
    {
        // Arrange
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var stack = this.CreateItem(12, 137);
        stack.Definition!.Durability = 20;
        stack.Durability = 16;
        Assert.That(await player.Inventory!.AddItemAsync(stack).ConfigureAwait(false), Is.True);

        var droppedItem = this.CreateItem(12, 137);
        Mock.Get(droppedItem).Setup(i => i.Definition).Returns(stack.Definition);
        droppedItem.Durability = 7;
        var drop = new DroppedItem(droppedItem, player.Position, player.CurrentMap!, player);
        await player.CurrentMap!.AddAsync(drop).ConfigureAwait(false);

        // Act
        var result = await drop.TryPickUpByAsync(player).ConfigureAwait(false);

        // Assert
        Assert.That(result.Success, Is.True);
        Assert.That(stack.Durability, Is.EqualTo(20), "The existing stack should be completed");
        Assert.That(droppedItem.Durability, Is.EqualTo(3), "The rest stays in its own item");
        Assert.That(player.Inventory.Items.Contains(droppedItem), Is.True, "The rest goes to the inventory");
    }

    /// <summary>Checks the browser's equipment filters on real drops processed by the offline hunter.</summary>
    [TestCase(true, true, 1, ExpectedResult = true)]
    [TestCase(true, true, 2, ExpectedResult = true)]
    [TestCase(true, true, 3, ExpectedResult = true)]
    [TestCase(true, false, 1, ExpectedResult = false)]
    [TestCase(true, true, 0, ExpectedResult = false)]
    [TestCase(false, true, 1, ExpectedResult = false)]
    public async ValueTask<bool> PicksGuardianGearWithBothSelectedBonusesAsync(bool guardian, bool luck, int option)
    {
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var item = this.CreateItem(0, 22);
        item.Definition!.ItemSlot = new ItemSlotType();
        var options = new Mock<ItemOptionDefinition>();
        options.Setup(o => o.PossibleOptions).Returns(guardian ? [new IncreasableItemOption { OptionType = ItemOptionTypes.GuardianOption }] : []);
        Mock.Get(item.Definition).Setup(d => d.PossibleItemOptions).Returns([options.Object]);
        if (luck)
        {
            item.ItemOptions.Add(new ItemOptionLink { ItemOption = new IncreasableItemOption { OptionType = ItemOptionTypes.Luck } });
        }

        if (option > 0)
        {
            item.ItemOptions.Add(new ItemOptionLink { ItemOption = new IncreasableItemOption { OptionType = ItemOptionTypes.Option }, Level = option });
        }

        var config = new MuHelperSettings { PickSelectItems = true, PickLevel380 = true, RequireLuck = true, RequireOption = true, ObtainRange = 5 };
        var drop = new DroppedItem(item, player.Position, player.CurrentMap!, player);
        await player.CurrentMap!.AddAsync(drop).ConfigureAwait(false);
        await new ItemPickupHandler(player, config).PickupItemsAsync().ConfigureAwait(false);
        return player.Inventory!.Items.Contains(item);
    }

    /// <summary>Named event materials still get picked up when both equipment bonuses are required.</summary>
    [Test]
    public async ValueTask PicksNamedSymbolWithoutEquipmentBonusesAsync()
    {
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var item = this.CreateItem(14, 29);
        item.Definition!.Name = "Symbol of Kundun";
        var config = new MuHelperSettings { PickSelectItems = true, PickExtraItems = true, ExtraItemNames = ["Symbol of Kundun"], RequireLuck = true, RequireOption = true, ObtainRange = 5 };
        var drop = new DroppedItem(item, player.Position, player.CurrentMap!, player);
        await player.CurrentMap!.AddAsync(drop).ConfigureAwait(false);
        await new ItemPickupHandler(player, config).PickupItemsAsync().ConfigureAwait(false);
        Assert.That(player.Inventory!.Items, Does.Contain(item));
    }

    /// <summary>Matches the event item that the player sees, with both formats of saved filters.</summary>
    /// <param name="name">The additional item name.</param>
    /// <param name="level">The event-box variant.</param>
    /// <param name="advanced">Whether this is a parsed filter.</param>
    /// <returns>Whether the actual drop entered the inventory.</returns>
    [TestCase("Medal", 5, false, ExpectedResult = true)]
    [TestCase("Medalha", 6, true, ExpectedResult = true)]
    [TestCase("Heart", 3, true, ExpectedResult = true)]
    [TestCase("Coração", 3, false, ExpectedResult = true)]
    [TestCase("Hear of Love", 3, false, ExpectedResult = true)]
    [TestCase("Heart", 5, false, ExpectedResult = false)]
    public async ValueTask<bool> PicksNamedEventBoxAsync(string name, byte level, bool advanced)
    {
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var item = this.CreateItem(14, 11);
        item.Definition!.Name = "Box of Luck";
        item.Level = level;
        var settings = new MuHelperSettings
        {
            PickSelectItems = true,
            PickExtraItems = true,
            ExtraItemNames = [name],
            ExtraItemFilters = advanced ? [new MuHelperItemFilter(name)] : null,
            ObtainRange = 5,
        };
        var drop = new DroppedItem(item, player.Position, player.CurrentMap!, player);
        await player.CurrentMap!.AddAsync(drop).ConfigureAwait(false);
        await new ItemPickupHandler(player, settings).PickupItemsAsync().ConfigureAwait(false);
        return player.Inventory!.Items.Contains(item);
    }

    /// <summary>A part of a name collects every item which contains it; the Sign of Lord is the Rena at level 3.</summary>
    /// <param name="number">The item number in group 14.</param>
    /// <param name="itemName">The name of the item definition.</param>
    /// <param name="level">The item level.</param>
    /// <param name="advanced">Whether this is a parsed filter.</param>
    /// <returns>Whether the filter "Sign" matches the item.</returns>
    [TestCase(21, "Rena", 3, true, ExpectedResult = true)]
    [TestCase(21, "Rena", 3, false, ExpectedResult = true)]
    [TestCase(21, "Rena", 0, true, ExpectedResult = false)]
    [TestCase(110, "Sign of Dimensions", 0, true, ExpectedResult = true)]
    public bool PartialNameMatchesEverySign(short number, string itemName, byte level, bool advanced)
    {
        var item = this.CreateItem(14, number);
        item.Definition!.Name = itemName;
        item.Level = level;
        return advanced
            ? new MuHelperItemFilter("Sign").Matches(item, CultureInfo.InvariantCulture)
            : MuHelperItemFilter.MatchesName(item, CultureInfo.InvariantCulture, "Sign");
    }

    private async ValueTask<OfflinePlayer> CreateOfflinePlayerAsync()
    {
        return await PlayerTestHelper.CreateOfflineLevelingPlayerAsync(this._gameContext).ConfigureAwait(false);
    }

    private Item CreateItem(byte group, short number)
    {
        var definition = new Mock<ItemDefinition>();
        definition.SetupAllProperties();
        definition.Object.Group = group;
        definition.Object.Number = number;
        definition.Object.Width = 1;
        definition.Object.Height = 1;

        var item = new Mock<Item>();
        item.SetupAllProperties();
        item.Setup(i => i.Definition).Returns(definition.Object);
        item.Setup(i => i.ItemOptions).Returns(new List<ItemOptionLink>());
        item.Setup(i => i.ItemSetGroups).Returns(new List<ItemOfItemSet>());
        return item.Object;
    }

    /// <summary>
    /// Tests that a jewel pickup option only picks up actual jewels.
    /// </summary>
    [Test]
    public async ValueTask PickJewel_PicksUpJewelsOnlyAsync()
    {
        // Arrange
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        Assert.That(player.CurrentMap, Is.Not.Null);

        var config = new MuHelperSettings
        {
            PickSelectItems = true,
            PickJewel = true,
            ObtainRange = 5,
        };

        var handler = new ItemPickupHandler(player, config);

        var bless = this.CreateItem(14, 13);
        var chaos = this.CreateItem(12, 15);
        var potion = this.CreateItem(14, 0);
        var eye = this.CreateItem(14, 17);

        var blessDrop = new DroppedItem(bless, player.Position, player.CurrentMap!, player);
        var chaosDrop = new DroppedItem(chaos, player.Position, player.CurrentMap!, player);
        var potionDrop = new DroppedItem(potion, player.Position, player.CurrentMap!, player);
        var eyeDrop = new DroppedItem(eye, player.Position, player.CurrentMap!, player);

        await player.CurrentMap!.AddAsync(blessDrop).ConfigureAwait(false);
        await player.CurrentMap.AddAsync(chaosDrop).ConfigureAwait(false);
        await player.CurrentMap.AddAsync(potionDrop).ConfigureAwait(false);
        await player.CurrentMap.AddAsync(eyeDrop).ConfigureAwait(false);

        // Act
        await handler.PickupItemsAsync().ConfigureAwait(false);

        // Assert
        Assert.That(player.CurrentMap.GetObject(blessDrop.Id), Is.Null, "Bless should be picked up");
        Assert.That(player.CurrentMap.GetObject(chaosDrop.Id), Is.Null, "Chaos should be picked up");
        Assert.That(player.CurrentMap.GetObject(potionDrop.Id), Is.Not.Null, "Potion should NOT be picked up");
        Assert.That(player.CurrentMap.GetObject(eyeDrop.Id), Is.Not.Null, "Devil's Eye should NOT be picked up");
    }

    /// <summary>
    /// Tests that the minimum socket count option picks up the items with at least that many sockets, and
    /// nothing when it's off.
    /// </summary>
    /// <param name="pickSocketMinimum">The minimum socket count of the settings.</param>
    /// <param name="socketCount">The socket count of the dropped item.</param>
    /// <returns><c>True</c>, if the item was picked up.</returns>
    [TestCase(3, 0, ExpectedResult = false)]
    [TestCase(3, 2, ExpectedResult = false)]
    [TestCase(3, 3, ExpectedResult = true)]
    [TestCase(3, 5, ExpectedResult = true)]
    [TestCase(1, 1, ExpectedResult = true)]
    [TestCase(5, 4, ExpectedResult = false)]
    [TestCase(0, 5, ExpectedResult = false)]
    public async ValueTask<bool> PickSocketMinimum_PicksUpItemsWithEnoughSocketsAsync(int pickSocketMinimum, int socketCount)
    {
        // Arrange
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var config = new MuHelperSettings
        {
            PickSelectItems = true,
            PickSocketMinimum = pickSocketMinimum,
            ObtainRange = 5,
        };

        var handler = new ItemPickupHandler(player, config);
        var item = this.CreateItem(0, 26); // Flamberge, a socket sword
        item.SocketCount = socketCount;
        var drop = new DroppedItem(item, player.Position, player.CurrentMap!, player);
        await player.CurrentMap!.AddAsync(drop).ConfigureAwait(false);

        // Act
        await handler.PickupItemsAsync().ConfigureAwait(false);

        // Assert
        return player.CurrentMap.GetObject(drop.Id) is null;
    }

    /// <summary>Checks the complete filter from the saved browser configuration against a real drop.</summary>
    /// <param name="filter">The UTF-8 expression.</param>
    /// <param name="level">The item's enhancement level.</param>
    /// <param name="hasSkill">Whether the weapon grants a skill.</param>
    /// <returns>Whether the helper collected it.</returns>
    [TestCase("espada comprida +Skill +9", 9, true, ExpectedResult = true)]
    [TestCase("espada comprida +Skill +9", 8, true, ExpectedResult = false)]
    [TestCase("espada comprida +Skill +9", 10, false, ExpectedResult = false)]
    [TestCase("espada comprida +Luck +Opt 12", 10, true, ExpectedResult = false)]
    public async ValueTask<bool> PicksMatchingExtendedItemAsync(string filter, int level, bool hasSkill)
    {
        var text = System.Text.Encoding.UTF8.GetBytes(filter);
        var blob = new byte[257 + text.Length];
        blob[1] = 0x80;
        blob[27] = 0x80;
        blob[29] = 0x20;
        text.CopyTo(blob, 257);
        var player = await this.CreateOfflinePlayerAsync().ConfigureAwait(false);
        var handler = new ItemPickupHandler(player, MuHelperSettingsSerializer.TryDeserialize(blob));
        var item = this.CreateItem(0, 0);
        item.Definition!.Name = "Espada comprida";
        item.Level = (byte)level;
        item.HasSkill = hasSkill;
        var drop = new DroppedItem(item, player.Position, player.CurrentMap!, player);
        await player.CurrentMap!.AddAsync(drop).ConfigureAwait(false);
        await handler.PickupItemsAsync().ConfigureAwait(false);
        return player.CurrentMap.GetObject(drop.Id) is null;
    }
}