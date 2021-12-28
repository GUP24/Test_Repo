Create Procedure stage.sp_FC_get_FileCreator_Paramaters_ETSEMail
(
	@intJobsID int,
	@BurstSP VarChar (max)
)

As
Begin

	Update D
		Set D.Field16 = D2.Field6
	From DataIOGeneric_1 D
	inner Join 
	(Select
		Field5,
		Max (Field6) As Field6,
		Field7,
		Field8
	From DataIOGeneric_1
	Where	mapJobID = @intJobsID
		And mapActionCode In ('N','C')
		And mapErrorCode Is Null
	Group By
		Field5,
		Field7,
		Field8) D2
	On	D2.Field5 = D.Field5
	And	D2.Field7 = D.Field7
	And D2.Field8 = D.Field8
	Where	D.mapJobID = @intJobsID
		And D.mapActionCode In ('N','C')
		And D.mapErrorCode Is Null

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_' + D.Field5 + '_' + D.Field16 + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		Cast (Cast (MFC.mapFileCreatorID + Cast (Field5 As Int) As VarChar) + Cast (Cast (Right (Field16,3) As Int) As VarChar) As Int),
--		Row_Number() Over(Order By Field5) + 2000000,
		MT.TableName,
		MFC.UseSQL,
		Replace (MFC.SQLStatement,'/*BurstCriteria*/',' and Field5 = ''' + D.Field5 + ''' and Field16 = ''' + D.Field16 + ''' '),
		MFC.ProcessOrder,
		0 as UseStandard,
		MFC.SortFile,
		MFC.MapFileTypesID,
		MFC.ExcelSheetName,
		ISNULL( (SELECT 'Server=' + ServerName + ';Database=' + DatabaseName + ';Trusted_Connection=yes;'
					FROM mapServerAddresses
					WHERE mapServerAddressesID = MFC.SourceServerID), '') as ConnectionString
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join mapTables MT
		on MFF.mapTablesID = MT.mapTablesID
	Inner Join DataIOGeneric_1 D
		On	mapJobID = @intJobsID
		And mapActionCode In ('N','C')
		And mapErrorCode Is Null
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP

End
Go

Exec dba.StageToDBO
Go
