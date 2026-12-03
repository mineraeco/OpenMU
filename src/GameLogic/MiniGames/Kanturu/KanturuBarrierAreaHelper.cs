// <copyright file="KanturuBarrierAreaHelper.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.MiniGames.Kanturu;

/// <summary>
/// Enumerates the terrain cells of the Elphis barrier areas.
/// </summary>
internal static class KanturuBarrierAreaHelper
{
    /// <summary>Gets the horizontal strips where opening the refinery removes a wall.</summary>
    /// <param name="closed">The map's default terrain.</param>
    /// <param name="open">The refinery terrain variant.</param>
    /// <param name="fallback">Configured areas for maps without a terrain variant.</param>
    /// <returns>The rectangles to open on both the server and client.</returns>
    public static IReadOnlyList<KanturuTerrainArea> GetWallChanges(byte[]? closed, byte[]? open, IEnumerable<KanturuTerrainArea> fallback)
    {
        const int width = 256;
        const int header = 3;
        const byte wall = (byte)MUnique.OpenMU.DataModel.Configuration.TerrainAttributeType.Blocked;
        if (closed?.Length != header + (width * width) || open?.Length != closed.Length)
        {
            return fallback.ToArray();
        }

        var result = new List<KanturuTerrainArea>();
        for (var row = 0; row < width; row++)
        {
            var offset = header + (row * width);
            var start = 0;
            for (var x = 0; x <= width; x++)
            {
                if (x < width && (closed[offset + x] & wall) != 0 && (open[offset + x] & wall) == 0)
                {
                    continue;
                }

                if (start < x)
                {
                    result.Add(new KanturuTerrainArea { StartX = (byte)start, EndX = (byte)(x - 1), StartY = (byte)row, EndY = (byte)row });
                }

                start = x + 1;
            }
        }

        return result;
    }

    /// <summary>
    /// Enumerates every cell covered by the given areas, inclusive.
    /// </summary>
    /// <param name="areas">The terrain areas to expand.</param>
    /// <returns>Every cell covered by the areas.</returns>
    public static IEnumerable<(byte X, byte Y)> EnumerateCells(IEnumerable<KanturuTerrainArea> areas)
    {
        // int loop variables: byte would wrap 255 -> 0 and loop forever
        // when an area touches the map border.
        foreach (var area in areas)
        {
            for (var x = (int)area.StartX; x <= area.EndX; x++)
            {
                for (var y = (int)area.StartY; y <= area.EndY; y++)
                {
                    yield return ((byte)x, (byte)y);
                }
            }
        }
    }
}
