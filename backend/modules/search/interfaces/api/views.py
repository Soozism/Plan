"""Search API view (BR-04). Mounted at /api/v1/search/.

  GET /search/?q=&types=task,project,contact,note,goal,habit
              &page=&page_size=
  -> {"query": str, "total": int,
      "groups": [{"type": str, "total": int,
                  "items": [{"id","type","title","subtitle","url",
                             "updated_at"}]}]}

Empty ``q`` returns empty groups (palette initial state), not an error.
Unknown types are a 400 (shape A).
"""
from rest_framework.exceptions import ValidationError
from rest_framework.permissions import IsAuthenticated
from rest_framework.response import Response
from drf_spectacular.types import OpenApiTypes
from drf_spectacular.utils import extend_schema
from rest_framework.views import APIView

from modules.search.application.services import ALL_TYPES, TYPE_ALIASES, search
from shared.pagination import parse_pagination_params


@extend_schema(responses=OpenApiTypes.OBJECT)
class SearchView(APIView):
    permission_classes = [IsAuthenticated]

    def get(self, request):
        params = request.query_params
        types = None
        raw_types = (params.get("types") or params.get("type") or "").strip()
        if raw_types:
            types = [t.strip() for t in raw_types.split(",") if t.strip()]
            unknown = [t for t in types if TYPE_ALIASES.get(t, t) not in ALL_TYPES]
            if unknown:
                raise ValidationError(
                    {"types": [f"Unknown search type(s): {', '.join(unknown)}"]}
                )
        page_params = parse_pagination_params(params)
        result = search(
            request.user,
            params.get("q", ""),
            types,
            page=page_params.page,
            page_size=page_params.page_size,
        )
        result["page"] = page_params.page
        result["page_size"] = page_params.page_size
        return Response(result)
