ARG OPENMU_IMAGE
FROM ${OPENMU_IMAGE} AS openmu
FROM mcr.microsoft.com/dotnet/sdk:10.0-alpine AS build
COPY --from=openmu /app /openmu
WORKDIR /work
COPY CombatPower.csproj *.cs *.json ./
RUN dotnet publish CombatPower.csproj -c Release -p:OpenMuDir=/openmu -o /out
FROM openmu
COPY --from=build /out/CombatPower.dll /out/references.json /out/skill-delays.json /app/
ENTRYPOINT ["dotnet","exec","--runtimeconfig","/app/MUnique.OpenMU.Startup.runtimeconfig.json","--depsfile","/app/MUnique.OpenMU.Startup.deps.json","/app/CombatPower.dll"]
CMD []
