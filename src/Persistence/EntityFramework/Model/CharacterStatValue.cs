// <copyright file="CharacterStatValue.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.Persistence.EntityFramework.Model;

// ReSharper disable UnusedAutoPropertyAccessor.Local They're used by the entity framework core (reflection).
using System.ComponentModel.DataAnnotations.Schema;

/// <summary>
/// Subset of a <see cref="StatAttribute"/> of a character, used by the guild server to read single values, like the resets.
/// </summary>
[Table(nameof(StatAttribute), Schema = "data")]
public class CharacterStatValue
{
    /// <summary>
    /// Gets the identifier.
    /// </summary>
    public Guid Id { get; private set; }

    /// <summary>
    /// Gets the identifier of the character.
    /// </summary>
    public Guid? CharacterId { get; private set; }

    /// <summary>
    /// Gets the identifier of the attribute definition.
    /// </summary>
    public Guid? DefinitionId { get; private set; }

    /// <summary>
    /// Gets the value.
    /// </summary>
    public float Value { get; private set; }
}
