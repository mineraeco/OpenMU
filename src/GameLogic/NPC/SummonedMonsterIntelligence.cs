// <copyright file="SummonedMonsterIntelligence.cs" company="MUnique">
// Licensed under the MIT License. See LICENSE file in the project root for full license information.
// </copyright>

namespace MUnique.OpenMU.GameLogic.NPC;

using MUnique.OpenMU.GameLogic.PlayerActions.Items;
using MUnique.OpenMU.GameLogic.Views.Pet;

/// <summary>
/// The intelligence for a summoned monster.
/// It's basically the same as for the <see cref="BasicMonsterIntelligence"/>, but chooses monsters as targets.
/// </summary>
/// <remarks>
/// The owner commands it like the Dark Raven (<see cref="PetBehaviour"/>): idle, attack the nearest monster,
/// attack together with the owner or attack one target until it dies.
/// </remarks>
public sealed class SummonedMonsterIntelligence : BasicMonsterIntelligence
{
    /// <summary>
    /// How far from the owner the summon looks for targets.
    /// </summary>
    private const int SearchRange = 8;

    /// <summary>
    /// Initializes a new instance of the <see cref="SummonedMonsterIntelligence"/> class.
    /// </summary>
    /// <param name="owner">The owner.</param>
    /// <param name="behaviour">The behaviour it starts with.</param>
    public SummonedMonsterIntelligence(Player owner, PetBehaviour behaviour = PetBehaviour.AttackRandom)
    {
        this.Owner = owner;
        this.Behaviour = behaviour == PetBehaviour.AttackTarget ? PetBehaviour.AttackRandom : behaviour;

        // Summons should be allowed to walk within safezones to follow their owner.
        this.CanWalkOnSafezone = true;
    }

    /// <summary>
    /// Gets the owner of the summoned monster.
    /// </summary>
    public Player Owner { get; }

    /// <summary>
    /// Gets the behaviour commanded by the owner.
    /// </summary>
    public PetBehaviour Behaviour { get; private set; }

    /// <summary>
    /// Gets the target of <see cref="PetBehaviour.AttackTarget"/>.
    /// </summary>
    public IAttackable? CommandedTarget { get; private set; }

    /// <summary>
    /// Sets the behaviour commanded by the owner and tells the owner about it.
    /// </summary>
    /// <param name="behaviour">The behaviour.</param>
    /// <param name="target">The target of <see cref="PetBehaviour.AttackTarget"/>.</param>
    public async ValueTask SetBehaviourAsync(PetBehaviour behaviour, IAttackable? target)
    {
        if (behaviour == PetBehaviour.AttackTarget && !this.IsValidTarget(target))
        {
            behaviour = this.Behaviour == PetBehaviour.AttackTarget ? PetBehaviour.Idle : this.Behaviour;
            target = null;
        }

        this.Behaviour = behaviour;
        this.CommandedTarget = behaviour == PetBehaviour.AttackTarget ? target : null;
        await this.Owner.InvokeViewPlugInAsync<ISummonBehaviourChangedViewPlugIn>(p => p.SummonBehaviourChangedAsync(this.Behaviour, this.CommandedTarget)).ConfigureAwait(false);
    }

    /// <inheritdoc />
    public override void RegisterHit(IAttacker attacker)
    {
        if (attacker == this.Owner || this.Behaviour != PetBehaviour.AttackRandom)
        {
            // Never attack the owner; the other commands choose their own targets.
            return;
        }

        if (this.CurrentTarget is null
            || attacker.IsInRange(this.Npc.Position, this.Npc.Definition.AttackRange))
        {
            base.RegisterHit(attacker);
        }
    }

    /// <inheritdoc />
    protected override async ValueTask<IAttackable?> ResolveTargetAsync()
    {
        switch (this.Behaviour)
        {
            case PetBehaviour.Idle:
                return null;
            case PetBehaviour.AttackWithOwner:
                return this.Owner.LastAttackedTarget.TryGetTarget(out var ownerTarget) && this.IsValidTarget(ownerTarget)
                    ? ownerTarget
                    : null;
            case PetBehaviour.AttackTarget:
                if (this.IsValidTarget(this.CommandedTarget))
                {
                    return this.CommandedTarget;
                }

                // Like the raven, it rests once its target is gone.
                await this.SetBehaviourAsync(PetBehaviour.Idle, null).ConfigureAwait(false);
                return null;
            default:
                return await base.ResolveTargetAsync().ConfigureAwait(false);
        }
    }

    /// <inheritdoc />
    protected override ValueTask<IAttackable?> SearchNextTargetAsync()
    {
        var currentMap = this.Owner.CurrentMap;

        // The search radius is centered on the owner, but sight is checked from the
        // summon itself: it only attacks what it can actually see, and otherwise
        // approaches the nearest target instead of idling.
        var nextTarget = NpcTargetSelection.GetNearestPreferVisible(
            currentMap?.GetAttackablesInRange(this.Owner.Position, SearchRange)
                .Where(o => o is Monster { SummonedBy: null, IsAlive: true })
                .OfType<NonPlayerCharacter>()
            ?? [],
            this.Npc,
            candidate => candidate.GetDistanceTo(this.Owner));

        return ValueTask.FromResult((IAttackable?)nextTarget);
    }

    /// <inheritdoc />
    protected override async ValueTask<bool> CanAttackAsync()
    {
        var maxDistance = this.CurrentTarget is null ? 2 : 5;
        var distanceToOwner = this.Owner.GetDistanceTo(this.Npc);
        if (distanceToOwner > maxDistance && this.Owner.IsAlive)
        {
            // follow the player
            var target = this.Monster.CurrentMap!.Terrain.GetRandomCoordinate(this.Owner.Position, 2);
            if (this.Monster.Observers.Contains(this.Owner))
            {
                await this.Monster.WalkToAsync(target).ConfigureAwait(false);
            }
            else
            {
                await this.Monster.MoveAsync(target).ConfigureAwait(false);
            }

            return false;
        }

        return true;
    }

    private bool IsValidTarget([System.Diagnostics.CodeAnalysis.NotNullWhen(true)] IAttackable? target)
    {
        return target is Monster { SummonedBy: null, IsAlive: true } monster
               && monster.Definition.ObjectKind != NpcObjectKind.Guard
               && monster.CurrentMap == this.Owner.CurrentMap
               && monster.IsInRange(this.Owner.Position, SearchRange);
    }
}
