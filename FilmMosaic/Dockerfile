FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src

# copy csproj & restore
COPY ["FilmMosaic.csproj", "./"]
RUN dotnet restore "FilmMosaic.csproj"

# copy everything else and publish
COPY . .
RUN dotnet publish "FilmMosaic.csproj" -c Release -o /app/publish /p:UseAppHost=false

FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS runtime
WORKDIR /app

# bind to 0.0.0.0:80
ENV ASPNETCORE_URLS=http://+:80
EXPOSE 80

COPY --from=build /app/publish .
ENTRYPOINT ["dotnet", "FilmMosaic.dll"]
