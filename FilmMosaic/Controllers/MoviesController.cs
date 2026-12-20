using FilmMosaic.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace FilmMosaic.Controllers
{
    [Authorize]
    public class MoviesController : Controller
    {
        private readonly IOmdbClient _omdb;
        private readonly IMovieCatalog _catalog;

        public MoviesController(IOmdbClient omdb, IMovieCatalog catalog)
        {
            _omdb = omdb;
            _catalog = catalog;
        }

        public async Task<IActionResult> Index()
        {
            var list = await _catalog.GetAllAsync();
            return View(list);
        }

        public async Task<IActionResult> Search(string? q, int page = 1)
        {
            ViewBag.Query = q;
            if (string.IsNullOrWhiteSpace(q)) return View();
            var result = await _omdb.SearchAsync(q, page);
            return View(result);
        }

        public async Task<IActionResult> Details(string id)
        {
            var movie = await _omdb.GetByImdbIdAsync(id);
            if (movie == null || !string.Equals(movie.Response, "True", StringComparison.OrdinalIgnoreCase))
                return NotFound();
            return View(movie);
        }

        [HttpPost, ValidateAntiForgeryToken]
        [Authorize(Roles = "Administrator")]
        public async Task<IActionResult> AddToCatalog(string id)
        {
            var movie = await _omdb.GetByImdbIdAsync(id);
            if (movie == null || !string.Equals(movie.Response, "True", StringComparison.OrdinalIgnoreCase))
                return NotFound();

            await _catalog.AddAsync(movie);
            return RedirectToAction(nameof(Index));
        }

        [HttpPost, ValidateAntiForgeryToken]
        [Authorize(Roles = "Administrator")]
        public async Task<IActionResult> Delete(int id)
        {
            await _catalog.RemoveAsync(id);
            return RedirectToAction(nameof(Index));
        }
    }
}
