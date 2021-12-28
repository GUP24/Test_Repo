Create Procedure stage.sp_FC_get_Paramaters_Fineos_FUTA_SUTA_Report
(
	@intJobsID int,
	@BurstSP VarChar (max)
)

As
Begin

	Select Distinct
		Field14,
		Dense_Rank () Over (Order By Field14 Desc) As Field60
	Into #TmpDIO
	From DataIOGeneric
	Where mapJobID = @intJobsID
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_' + RTrim (D.Field14) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		Cast ('1' + Cast (MFC.mapFileCreatorID As VarChar) As Int) + Cast (T.Field60 As Int),
		MT.TableName,
		MFC.UseSQL,
		Replace (MFC.SQLStatement,'/*BurstCriteria*/',' and Field14 = ''' + D.Field14 + ''' '),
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
	Inner Join DataIOGeneric D
		On	mapJobID = @intJobsID
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Inner Join #TmpDIO T
		On T.Field14 = D.Field14
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP

	Union All

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_' + RTrim (D.Field14) + 'Policy Holder Name Not Found'  + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		(Cast ('1' + Cast (MFC.mapFileCreatorID As VarChar) As Int) + Cast (T.Field60 As Int)) * 10,
		MT.TableName,
		MFC.UseSQL,
		Replace (MFC.SQLStatement,'/*BurstCriteria*/',' and Field14 = ''' + D.Field14 + ''' '),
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
	Inner Join DataIOGeneric D
		On	mapJobID = @intJobsID
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Inner Join #TmpDIO T
		On T.Field14 = D.Field14
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And IsNull (D.Field3,'') = ''
		And IsNull (D.Field14,'') Not Like '%Email Address Not Found%'
		And MFC.BurstSP = @BurstSP
	Order By Filename

End
Go

Exec dba.StageToDBO
Go
