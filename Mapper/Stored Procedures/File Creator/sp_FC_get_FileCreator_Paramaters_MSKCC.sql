Create Procedure [stage].[sp_FC_get_FileCreator_Paramaters_MSKCC]
(
	@intJobsID int,
	@BurstSP VarChar (max)
)

As
Begin

	DECLARE @intError  int
	DECLARE @varMessage  varchar(255)
	DECLARE @varSPName  varchar(50)

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier1_' + RTrim (D.Field50) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		Cast ('1' + Cast (MFC.mapFileCreatorID As VarChar) As Int) + Cast (Field60 As Int),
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
		And D.Field50 Is Not Null
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP

	Union All

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier2_' + Rtrim (D.Field51) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		Cast ('2' + Cast (MFC.mapFileCreatorID As VarChar) As Int) + Cast (Field61 As Int),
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
		And D.Field51 Is Not Null
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP

	Union All

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Tier3_' + RTrim (D.Field52) + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		Cast ('3' + Cast (MFC.mapFileCreatorID As VarChar) As Int) + Cast (Field62 As Int),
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
		And D.Field52 Is Not Null
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP

	Union All

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_Nursing_' + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		Cast ('10' + Cast (MFC.mapFileCreatorID As VarChar) As Int),
		MT.TableName,
		MFC.UseSQL,
		Replace (MFC.SQLStatement,'/*BurstCriteria*/',' and Field54 In (''Nurse Anesthetist Job Group'',''Nursing'',''Nursing Support Job Group'') Order By Field4, Field1, Field2, Field3, Field5, Cast (Field18 As DateTime), Field14'),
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
		And D.Field54 In ('Nursing')
		And MFC.BurstSP = @BurstSP

End

go
dba.stagetodbo
go
