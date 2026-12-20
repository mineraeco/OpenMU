// <copyright file="ScaledElement.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic;

using MUnique.OpenMU.AttributeSystem;

/// <summary>
/// An element whose value is another element's, raised by a share of itself: a master skill which increases a buff's
/// effect by some percent.
/// </summary>
internal sealed class ScaledElement : IElement
{
    private readonly IElement _element;
    private readonly float _share;

    /// <summary>
    /// Initializes a new instance of the <see cref="ScaledElement"/> class.
    /// </summary>
    /// <param name="element">The element.</param>
    /// <param name="share">The share by which the value is raised, e.g. 0.1 for ten percent.</param>
    public ScaledElement(IElement element, float share)
    {
        this._element = element;
        this._share = share;
        this._element.ValueChanged += (_, _) => this.ValueChanged?.Invoke(this, EventArgs.Empty);
    }

    /// <inheritdoc />
    public event EventHandler? ValueChanged;

    /// <inheritdoc />
    public float Value => this._element.Value * (1 + this._share);

    /// <inheritdoc />
    public AggregateType AggregateType => this._element.AggregateType;

    /// <inheritdoc />
    public override string ToString() => $"{this.Value} ({this.AggregateType})";
}
