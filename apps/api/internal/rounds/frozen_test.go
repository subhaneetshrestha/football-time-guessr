package rounds

import (
	"encoding/json"
	"errors"
	"reflect"
	"strings"
	"testing"
	"time"
)

func TestImageKey(t *testing.T) {
	tests := []struct {
		name    string
		url     string
		want    string
		wantErr bool
	}{
		{"jpg", "https://upload.wikimedia.org/a/b/File.jpg", "images/Q1.jpg", false},
		{"upper case extension", "https://upload.wikimedia.org/a/File.JPG", "images/Q1.jpg", false},
		{"query is ignored", "https://upload.wikimedia.org/a/File.jpeg?utm_source=commons&x=.png", "images/Q1.jpeg", false},
		{"no extension", "https://upload.wikimedia.org/a/File", "", true},
		{"odd extension", "https://upload.wikimedia.org/a/File.j%20g", "", true},
		{"bad URL", "https://exa mple.test/%zz", "", true},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			got, err := ImageKey(Photo{ID: "Q1", ImageURL: tc.url})
			if (err != nil) != tc.wantErr || got != tc.want {
				t.Errorf("ImageKey = %q, %v; want %q, error %v", got, err, tc.want, tc.wantErr)
			}
		})
	}
}

func TestFrozenRoundTrip(t *testing.T) {
	c := testCatalog(t)
	for _, n := range []Number{1, 2, 57} {
		want := Pick(c, n)
		f, err := Freeze(want)
		if err != nil {
			t.Fatal(err)
		}
		raw, err := json.Marshal(f)
		if err != nil {
			t.Fatal(err)
		}
		var back Frozen
		if err := json.Unmarshal(raw, &back); err != nil {
			t.Fatal(err)
		}
		got, err := back.Round(func(p FrozenPhoto) (string, error) { return "https://bucket.test/" + p.Image, nil })
		if err != nil {
			t.Fatal(err)
		}
		for i := range want.Photos {
			want.Photos[i].ImageURL = "https://bucket.test/" + f.Photos[i].Image
			want.Photos[i].Views, want.Photos[i].UploadedAt = 0, time.Time{}
		}
		if !reflect.DeepEqual(got, want) {
			t.Errorf("round %d did not survive freezing\n got %+v\nwant %+v", n, got, want)
		}
	}
}

func TestFrozenRoundPropagatesImageError(t *testing.T) {
	f, err := Freeze(Pick(testCatalog(t), 3))
	if err != nil {
		t.Fatal(err)
	}
	if _, err := f.Round(func(FrozenPhoto) (string, error) { return "", errors.New("no signing") }); err == nil {
		t.Error("Round succeeded although an image URL failed")
	}
}

func TestCatalogPhoto(t *testing.T) {
	c := testCatalog(t)
	if p, ok := c.Photo("Q007"); !ok || p.ID != "Q007" {
		t.Errorf("Photo(Q007) = %+v, %v", p, ok)
	}
	if _, ok := c.Photo("nope"); ok {
		t.Error("found a photo that is not in the catalog")
	}
}

func TestFrozenRoundRejects(t *testing.T) {
	good, err := Freeze(Pick(testCatalog(t), 3))
	if err != nil {
		t.Fatal(err)
	}
	tests := []struct {
		name   string
		mutate func(*Frozen)
		want   string
	}{
		{"future version", func(f *Frozen) { f.Version = 2 }, "version"},
		{"number zero", func(f *Frozen) { f.Number = 0 }, "number"},
		{"no photos", func(f *Frozen) { f.Photos = nil }, "photos"},
		{"missing image", func(f *Frozen) { f.Photos = append([]FrozenPhoto(nil), f.Photos...); f.Photos[0].Image = "" }, "image"},
	}
	for _, tc := range tests {
		t.Run(tc.name, func(t *testing.T) {
			f := good
			tc.mutate(&f)
			if _, err := f.Round(func(p FrozenPhoto) (string, error) { return "u", nil }); err == nil || !strings.Contains(err.Error(), tc.want) {
				t.Errorf("err = %v, want it to mention %q", err, tc.want)
			}
		})
	}
}
