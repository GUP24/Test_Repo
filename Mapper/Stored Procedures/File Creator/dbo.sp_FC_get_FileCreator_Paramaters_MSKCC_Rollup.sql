Create Procedure stage.sp_FC_get_FileCreator_Paramaters_MSKCC_Rollup
(
	@intJobsID int,
	@BurstSP VarChar (max)
)

As
Begin

	Select Distinct
		KeyField1,
		KeyField2,
		KeyField3,
		Dense_Rank () Over (Order By Field50 Desc) As Field60,
		Dense_Rank () Over (Order By Field51 Desc) As Field61,
		Dense_Rank () Over (Order By Field52 Desc) As Field62
	Into #TmpDIO
	From DataIOGenericFMLA
	Where mapJobID = @intJobsID
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier1_' + RTrim (D.Field50) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		Cast ('1' + Cast (MFC.mapFileCreatorID As VarChar) As Int) + Cast (T.Field60 As Int),
		MT.TableName,
		MFC.UseSQL,
		Replace (MFC.SQLStatement,'/*BurstCriteria*/',' and Field50 = ''' + D.Field50 + ''' ') + ' Order By Field1, Field2, Field3, Field5, Cast (Field18 As DateTime), Field14',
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
	Inner Join DataIOGenericFMLA D
		On	mapJobID = @intJobsID
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Inner Join #TmpDIO T
		On T.KeyField1 = D.KeyField1
		And	T.KeyField2 = D.KeyField2
		And	T.KeyField3 = D.KeyField3
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP
		And dbo.mapValidEmail (D.Field50) = 1
		And 2 = 1
	Union All

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier2_' + Rtrim (D.Field51) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		Cast ('2' + Cast (MFC.mapFileCreatorID As VarChar) As Int) + Cast (T.Field61 As Int),
		MT.TableName,
		MFC.UseSQL,
		Replace (MFC.SQLStatement,'/*BurstCriteria*/',' and Field51 = ''' + D.Field51 + ''' ') + ' Order By Field4, Field1, Field2, Field3, Field5, Cast (Field18 As DateTime), Field14',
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
	Inner Join DataIOGenericFMLA D
		On	mapJobID = @intJobsID
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Inner Join #TmpDIO T
		On T.KeyField1 = D.KeyField1
		And	T.KeyField2 = D.KeyField2
		And	T.KeyField3 = D.KeyField3
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP
		And dbo.mapValidEmail (D.Field51) = 1
		And 2 = 1
	Union All

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier3_' + RTrim (D.Field52) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		Cast ('3' + Cast (MFC.mapFileCreatorID As VarChar) As Int) + Cast (T.Field62 As Int),
		MT.TableName,
		MFC.UseSQL,
		Replace (MFC.SQLStatement,'/*BurstCriteria*/',' and Field52 = ''' + D.Field52 + ''' ') + ' Order By Field4, Field1, Field2, Field3, Field5, Cast (Field18 As DateTime), Field14',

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
	Inner Join DataIOGenericFMLA D
		On	mapJobID = @intJobsID
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Inner Join #TmpDIO T
		On T.KeyField1 = D.KeyField1
		And	T.KeyField2 = D.KeyField2
		And	T.KeyField3 = D.KeyField3
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP
		And dbo.mapValidEmail (D.Field52) = 1
		And 2 = 1

	Union All

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Nursing' + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		Cast ('10' + Cast (MFC.mapFileCreatorID As VarChar) As Int),
		MT.TableName,
		MFC.UseSQL,
--		Replace (MFC.SQLStatement,'/*BurstCriteria*/',' And (Field54 In (''Nursing'',''Nursing Support Job Group'',''Nurse Anesthetist Job Group'') or Field53 = ''Nurse Practitioner'' or Field51	= ''mccormi1@mskcc.org'') Order By Field4, Field1, Field2, Field3, Field5, Cast (Field18 As DateTime), Field14'),
		Replace (MFC.SQLStatement,'/*BurstCriteria*/','And Field55 = ''Y'''),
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
	Inner Join DataIOGenericFMLA D
		On	mapJobID = @intJobsID
		And mapRecordType = 'DT'
		And mapDirectionFlag = 0
		And mapErrorCode Is Null
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And Field55 = 'Y'
		And MFC.BurstSP = @BurstSP

End
Go

Exec dba.StageToDBO
Go