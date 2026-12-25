from django.urls import include, path

urlpatterns = [path("", include("modules.relations.interfaces.api.urls"))]
