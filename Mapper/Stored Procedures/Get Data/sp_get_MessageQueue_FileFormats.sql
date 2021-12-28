Create Procedure stage.sp_get_MessageQueue_FileFormats
	(
		@mapFileFormatsId  as int
	)

As Begin

	Select 
		FF.FieldOrder,
		FF.FieldName,
		FF.HeaderName
	From mapFieldFormats FF
	Where FF.mapFileFormatsId = @mapFileFormatsId
	Order By FieldOrder

End

go
dba.stagetodbo
go
