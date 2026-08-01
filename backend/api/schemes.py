from fastapi import APIRouter

from models.scheme_request import SchemeRequest
from services.scheme_service import SchemeService
from database.crud import save_scheme_query

router = APIRouter()


@router.get("/schemes")
def get_schemes(search: str = ""):

    if search:
        results = SchemeService.search(search)
        try:
            save_scheme_query(
                query_type="search",
                search_term=search,
                result_count=len(results),
            )
        except Exception as db_error:
            print(f"[scheme_queries] failed to save: {db_error}")
        return results

    results = SchemeService.get_all()
    try:
        save_scheme_query(
            query_type="list_all",
            result_count=len(results),
        )
    except Exception as db_error:
        print(f"[scheme_queries] failed to save: {db_error}")
    return results


@router.post("/schemes/recommend")
def recommend_schemes(request: SchemeRequest):

    results = SchemeService.recommend(
        crop=request.crop,
        state=request.state,
    )

    try:
        save_scheme_query(
            query_type="recommend",
            crop=request.crop,
            state=request.state,
            result_count=len(results),
        )
    except Exception as db_error:
        print(f"[scheme_queries] failed to save: {db_error}")

    return results
