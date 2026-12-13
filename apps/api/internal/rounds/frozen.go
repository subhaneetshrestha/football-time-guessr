package rounds

import (
	"errors"
	"fmt"
	"net/url"
	"path"
	"regexp"
	"strings"
	"time"
)

// FrozenVersion is the manifest format that Freeze writes and Frozen.Round reads.
const FrozenVersion = 1

// Frozen is a round as stored in the archive bucket. It names each image by its
// bucket-relative key, so the bucket's base URL can change without rewriting rounds.
type Frozen struct {
	Version  int           `json:"version"`
	Number   Number        `json:"number"`
	Timeline Timeline      `json:"timeline"`
	Photos   []FrozenPhoto `json:"photos"`
}

// FrozenPhoto is one photo of a frozen round. Image is a key such as images/Q123.jpg.
type FrozenPhoto struct {
	ID            string        `json:"id"`
	Image         string        `json:"image"`
	TakenAt       time.Time     `json:"takenAt"`
	DatePrecision DatePrecision `json:"datePrecision"`
	Title         string        `json:"title"`
	Description   string        `json:"description"`
	Location      Location      `json:"location"`
	Difficulty    Difficulty    `json:"difficulty"`
	Attribution   Attribution   `json:"attribution"`
}

var imageExt = regexp.MustCompile(`^\.[a-z0-9]+$`)

// ImageKey is where the archive keeps a copy of p's image: images/<id>.<ext>, with the
// extension taken from the path of the image URL.
func ImageKey(p Photo) (string, error) {
	u, err := url.Parse(p.ImageURL)
	if err != nil {
		return "", fmt.Errorf("parsing image URL of %s: %w", p.ID, err)
	}
	ext := strings.ToLower(path.Ext(u.Path))
	if !imageExt.MatchString(ext) {
		return "", fmt.Errorf("image URL of %s has no usable extension: %s", p.ID, u.Path)
	}
	return "images/" + p.ID + ext, nil
}

// Freeze converts r to its archive form.
func Freeze(r Round) (Frozen, error) {
	f := Frozen{Version: FrozenVersion, Number: r.Number, Timeline: r.Timeline, Photos: make([]FrozenPhoto, len(r.Photos))}
	for i, p := range r.Photos {
		key, err := ImageKey(p.Photo)
		if err != nil {
			return Frozen{}, err
		}
		f.Photos[i] = FrozenPhoto{
			ID:            p.ID,
			Image:         key,
			TakenAt:       p.TakenAt,
			DatePrecision: p.DatePrecision,
			Title:         p.Title,
			Description:   p.Description,
			Location:      p.Location,
			Difficulty:    p.Difficulty,
			Attribution:   p.Attribution,
		}
	}
	return f, nil
}

// Validate rejects a manifest from a format this code doesn't know or one that can't
// make a round.
func (f Frozen) Validate() error {
	if f.Version != FrozenVersion {
		return fmt.Errorf("unsupported frozen round version %d", f.Version)
	}
	if f.Number < 1 || len(f.Photos) == 0 {
		return errors.New("frozen round has no number or no photos")
	}
	for _, p := range f.Photos {
		if p.Image == "" {
			return fmt.Errorf("frozen photo %s has no image", p.ID)
		}
	}
	return nil
}

// Round turns f back into a Round. imageURL gives the URL that serves a photo's image.
func (f Frozen) Round(imageURL func(FrozenPhoto) (string, error)) (Round, error) {
	if err := f.Validate(); err != nil {
		return Round{}, err
	}
	r := Round{Number: f.Number, Date: f.Number.Day(), Timeline: f.Timeline, Photos: make([]RoundPhoto, len(f.Photos))}
	for i, p := range f.Photos {
		u, err := imageURL(p)
		if err != nil {
			return Round{}, fmt.Errorf("image of %s: %w", p.ID, err)
		}
		r.Photos[i] = RoundPhoto{
			Photo: Photo{
				ID:            p.ID,
				Title:         p.Title,
				Description:   p.Description,
				ImageURL:      u,
				TakenAt:       p.TakenAt,
				DatePrecision: p.DatePrecision,
				Location:      p.Location,
				Attribution:   p.Attribution,
			},
			Difficulty: p.Difficulty,
		}
	}
	return r, nil
}
