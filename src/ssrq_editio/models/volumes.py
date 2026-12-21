from enum import Enum
from typing import Annotated

from pydantic import BaseModel, BeforeValidator, Field, computed_field, model_validator
from ssrq_utils.lang.display import Lang
from ssrq_utils.uca import uca_complex_sort

from ssrq_editio.models.documents import DocumentType
from ssrq_editio.services.utils import build_project_url, parse_as_list_or_return


class VolumeType(str, Enum):
    TEI = "tei"
    REGISTER = "register"


class PersonName(BaseModel, frozen=True):
    forename: str
    namelink: str | None = None
    surname: str

    @model_validator(mode="before")
    @classmethod
    def from_legacy_name(cls, value: object) -> object:
        # Register metadata and older TEI files only provide a display name.
        if isinstance(value, str):
            forename, _, surname = " ".join(value.split()).rpartition(" ")
            return {"forename": forename, "surname": surname}
        return value

    def __str__(self) -> str:
        return " ".join(part for part in (self.forename, self.namelink, self.surname) if part)

    def sort_key(self) -> str:
        return f"{self.surname}, {self.forename}, {self.namelink or ''}".casefold()


def sorted_names(names: list[PersonName]) -> list[str]:
    return [str(name) for name in uca_complex_sort(names, "sort_key", None)]


class Volume(BaseModel):
    key: str
    sort_key: int
    kanton: str
    name: str
    prefix: str
    pdf: str | None
    translated_pdf: str | None = None
    literature: str | None
    project_page: str | None
    volume_type: VolumeType = VolumeType.TEI
    title: str = ""
    editor_names: list[PersonName] = Field(
        default_factory=list, validation_alias="editors", exclude=True
    )
    collaborator_names: list[PersonName] = Field(
        default_factory=list, validation_alias="collaborateurs", exclude=True
    )
    docs: int = 0

    @computed_field
    def editors(self) -> list[str]:
        return sorted_names(self.editor_names)

    @computed_field
    def collaborateurs(self) -> list[str]:
        return sorted_names(self.collaborator_names)

    @computed_field
    def machine_name(self) -> str:
        return self.name.replace(" ", "_").replace("/", "_")

    @property
    def is_register(self) -> bool:
        return self.volume_type is VolumeType.REGISTER

    def get_project_page_by_lang(self, lang: Lang = Lang.DE) -> str:
        """Retrieve the url of the project page in the specified language.

        Default language is German.

        Args:
            lang (Lang): Language enum object.

        Returns:
            str: URL of project page.
        """
        return build_project_url(lang, self.project_page)


class VolumeMeta(BaseModel):
    """Contains 'matedata" (means calculated information here)
    about a collection of documents (a volume)."""

    document_types: Annotated[list[DocumentType], BeforeValidator(parse_as_list_or_return)] = Field(
        ..., description="The types of documents in the volume."
    )
    first_year: int | None = Field(
        ...,
        description="The earliest year a document was created. Normalized in the Gregorian calendar.",
    )
    has_facs: bool
    last_year: int | None = Field(
        ...,
        description="The latest year a document was created. Normalized in the Gregorian calendar.",
    )

    @model_validator(mode="after")
    def compare_first_and_last_year(self):
        if (self.first_year and self.last_year) and (self.first_year > self.last_year):
            raise ValueError("The first year must be before the last year.")
        return self


class Volumes(BaseModel):
    volumes: tuple[Volume, ...]
