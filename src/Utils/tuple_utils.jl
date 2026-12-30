using Oceananigans: tupleit

#####
##### Some utilities for tupling
#####

Oceananigans.tupleit(::Nothing) = ()
Oceananigans.tupleit(t::NamedTuple) = t
Oceananigans.tupleit(t::Tuple) = t
Oceananigans.tupleit(nt) = tuple(nt)
Oceananigans.tupleit(nt::Vector) = tuple(nt...)

parenttuple(obj) = Tuple(f.data.parent for f in obj)

"""
$(TYPEDSIGNATURES)

Return a `NamedTuple` with keys `names` and values `f(name)`. The values are built by
recursing over `names`, so that each `name` is a compile-time constant when `names` is;
`f` should start with `Base.@constprop :aggressive` when its result type depends on `name`.
The recursion does not go through `map` or `ntuple`, so that calls to those functions
inside `f` are not mistaken for recursion by the compiler.
"""
@inline named_tuple(f, names::Tuple) = NamedTuple{names}(map_names(f, names))

@inline map_names(f, ::Tuple{}) = ()
@inline map_names(f, names::Tuple) = (f(first(names)), map_names(f, Base.tail(names))...)

"""
$(TYPEDSIGNATURES)

Call `f(Val(n), Val(name))` for each `name` in `names`, where `n` is the position of `name`.
"""
@inline function foreach_name(f::F, ::Val{names}) where {F, names}
    ntuple(Val(cld(length(names), 8))) do block
        @inline
        foreach_name_block(f, Val(names), Val(8 * (block - 1)))
    end
    return nothing
end

@noinline function foreach_name_block(f::F, ::Val{names}, ::Val{offset}) where {F, names, offset}
    ntuple(Val(min(8, length(names) - offset))) do i
        @inline
        n = offset + i
        f(Val(n), Val(names[n]))
        return nothing
    end
    return nothing
end

"""
$(TYPEDSIGNATURES)

Call `f(Val(n), Val(name))` for each property `name` of `nt`, where `n` is the position of `name`.
"""
@inline foreach_name(f::F, nt::NamedTuple) where F = foreach_name(f, Val(propertynames(nt)))

# Call `f(x, args...; kwargs...)` for each element `x` of the tuple `t`, unrolled so that `t` may be heterogeneous
@inline foreach_element(f, ::Tuple{}, args...; kwargs...) = nothing

@inline function foreach_element(f::F, t::Tuple, args::Vararg{Any, N}; kwargs...) where {F, N}
    f(first(t), args...; kwargs...)
    return foreach_element(f, Base.tail(t), args...; kwargs...)
end

@inline datatuple(obj::Nothing) = nothing
@inline datatuple(obj::AbstractArray) = obj
@inline datatuple(obj::Tuple) = Tuple(datatuple(o) for o in obj)
@inline datatuple(obj::NamedTuple) = NamedTuple{propertynames(obj)}(datatuple(o) for o in obj)
@inline datatuples(objs...) = (datatuple(obj) for obj in objs)
