// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MetaInfo {





@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MetaInfo);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
    return 'MetaInfo()';
}


}

/// @nodoc
class $MetaInfoCopyWith<$Res>  {
$MetaInfoCopyWith(MetaInfo _, $Res Function(MetaInfo) __);
}


/// Adds pattern-matching-related methods to [MetaInfo].
extension MetaInfoPatterns on MetaInfo {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( MetaInfo_Audio value)?  audio,TResult Function( MetaInfo_Photo value)?  photo,TResult Function( MetaInfo_Video value)?  video,required TResult orElse(),}){
final _that = this;
switch (_that) {
case MetaInfo_Audio() when audio != null:
return audio(_that);case MetaInfo_Photo() when photo != null:
return photo(_that);case MetaInfo_Video() when video != null:
return video(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( MetaInfo_Audio value)  audio,required TResult Function( MetaInfo_Photo value)  photo,required TResult Function( MetaInfo_Video value)  video,}){
final _that = this;
switch (_that) {
case MetaInfo_Audio():
return audio(_that);case MetaInfo_Photo():
return photo(_that);case MetaInfo_Video():
return video(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( MetaInfo_Audio value)?  audio,TResult? Function( MetaInfo_Photo value)?  photo,TResult? Function( MetaInfo_Video value)?  video,}){
final _that = this;
switch (_that) {
case MetaInfo_Audio() when audio != null:
return audio(_that);case MetaInfo_Photo() when photo != null:
return photo(_that);case MetaInfo_Video() when video != null:
return video(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( AudioMetaInfo audio)?  audio,TResult Function( PhotoMetaInfo photo)?  photo,TResult Function( VideoMetaInfo video)?  video,required TResult orElse(),}) {final _that = this;
switch (_that) {
case MetaInfo_Audio() when audio != null:
return audio(_that.audio);case MetaInfo_Photo() when photo != null:
return photo(_that.photo);case MetaInfo_Video() when video != null:
return video(_that.video);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( AudioMetaInfo audio)  audio,required TResult Function( PhotoMetaInfo photo)  photo,required TResult Function( VideoMetaInfo video)  video,}) {final _that = this;
switch (_that) {
case MetaInfo_Audio():
return audio(_that.audio);case MetaInfo_Photo():
return photo(_that.photo);case MetaInfo_Video():
return video(_that.video);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( AudioMetaInfo audio)?  audio,TResult? Function( PhotoMetaInfo photo)?  photo,TResult? Function( VideoMetaInfo video)?  video,}) {final _that = this;
switch (_that) {
case MetaInfo_Audio() when audio != null:
return audio(_that.audio);case MetaInfo_Photo() when photo != null:
return photo(_that.photo);case MetaInfo_Video() when video != null:
return video(_that.video);case _:
  return null;

}
}

}

/// @nodoc


class MetaInfo_Audio extends MetaInfo {
  const MetaInfo_Audio({required this.audio}): super._();
  

 final  AudioMetaInfo audio;

/// Create a copy of MetaInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MetaInfo_AudioCopyWith<MetaInfo_Audio> get copyWith => _$MetaInfo_AudioCopyWithImpl<MetaInfo_Audio>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MetaInfo_Audio&&(identical(other.audio, audio) || other.audio == audio));
}


@override
int get hashCode {
    return Object.hash(runtimeType,audio);
}

@override
String toString() {
    return 'MetaInfo.audio(audio: $audio)';
}


}

/// @nodoc
abstract mixin class $MetaInfo_AudioCopyWith<$Res> implements $MetaInfoCopyWith<$Res> {
  factory $MetaInfo_AudioCopyWith(MetaInfo_Audio value, $Res Function(MetaInfo_Audio) _then) = _$MetaInfo_AudioCopyWithImpl;
@useResult
$Res call({
 AudioMetaInfo audio
});




}
/// @nodoc
class _$MetaInfo_AudioCopyWithImpl<$Res>
    implements $MetaInfo_AudioCopyWith<$Res> {
  _$MetaInfo_AudioCopyWithImpl(this._self, this._then);

  final MetaInfo_Audio _self;
  final $Res Function(MetaInfo_Audio) _then;

/// Create a copy of MetaInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? audio = null,}) {
  return _then(MetaInfo_Audio(
audio: null == audio ? _self.audio : audio // ignore: cast_nullable_to_non_nullable
as AudioMetaInfo,
  ));
}


}

/// @nodoc


class MetaInfo_Photo extends MetaInfo {
  const MetaInfo_Photo({required this.photo}): super._();
  

 final  PhotoMetaInfo photo;

/// Create a copy of MetaInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MetaInfo_PhotoCopyWith<MetaInfo_Photo> get copyWith => _$MetaInfo_PhotoCopyWithImpl<MetaInfo_Photo>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MetaInfo_Photo&&(identical(other.photo, photo) || other.photo == photo));
}


@override
int get hashCode {
    return Object.hash(runtimeType,photo);
}

@override
String toString() {
    return 'MetaInfo.photo(photo: $photo)';
}


}

/// @nodoc
abstract mixin class $MetaInfo_PhotoCopyWith<$Res> implements $MetaInfoCopyWith<$Res> {
  factory $MetaInfo_PhotoCopyWith(MetaInfo_Photo value, $Res Function(MetaInfo_Photo) _then) = _$MetaInfo_PhotoCopyWithImpl;
@useResult
$Res call({
 PhotoMetaInfo photo
});




}
/// @nodoc
class _$MetaInfo_PhotoCopyWithImpl<$Res>
    implements $MetaInfo_PhotoCopyWith<$Res> {
  _$MetaInfo_PhotoCopyWithImpl(this._self, this._then);

  final MetaInfo_Photo _self;
  final $Res Function(MetaInfo_Photo) _then;

/// Create a copy of MetaInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? photo = null,}) {
  return _then(MetaInfo_Photo(
photo: null == photo ? _self.photo : photo // ignore: cast_nullable_to_non_nullable
as PhotoMetaInfo,
  ));
}


}

/// @nodoc


class MetaInfo_Video extends MetaInfo {
  const MetaInfo_Video({required this.video}): super._();
  

 final  VideoMetaInfo video;

/// Create a copy of MetaInfo
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MetaInfo_VideoCopyWith<MetaInfo_Video> get copyWith => _$MetaInfo_VideoCopyWithImpl<MetaInfo_Video>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is MetaInfo_Video&&(identical(other.video, video) || other.video == video));
}


@override
int get hashCode {
    return Object.hash(runtimeType,video);
}

@override
String toString() {
    return 'MetaInfo.video(video: $video)';
}


}

/// @nodoc
abstract mixin class $MetaInfo_VideoCopyWith<$Res> implements $MetaInfoCopyWith<$Res> {
  factory $MetaInfo_VideoCopyWith(MetaInfo_Video value, $Res Function(MetaInfo_Video) _then) = _$MetaInfo_VideoCopyWithImpl;
@useResult
$Res call({
 VideoMetaInfo video
});




}
/// @nodoc
class _$MetaInfo_VideoCopyWithImpl<$Res>
    implements $MetaInfo_VideoCopyWith<$Res> {
  _$MetaInfo_VideoCopyWithImpl(this._self, this._then);

  final MetaInfo_Video _self;
  final $Res Function(MetaInfo_Video) _then;

/// Create a copy of MetaInfo
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? video = null,}) {
  return _then(MetaInfo_Video(
video: null == video ? _self.video : video // ignore: cast_nullable_to_non_nullable
as VideoMetaInfo,
  ));
}


}

// dart format on
