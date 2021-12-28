Create Procedure [Stage].[sp_FC_get_Paramaters_ETSEMail_FYI_List_AMS]
(
	@intJobsID int,
	@BurstSP VarChar (max)
)

As
Begin

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_' + D.Field3 + '-' + D.DIV + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		
		Null as RowNumber ,

		MT.TableName,
		MFC.UseSQL,

		Replace(Replace(Replace (MFC.SQLStatement,
            '/*BurstCriteria_Policy*/', '''' + Replace(Rtrim(isnull(D.Field3,'')),'''','''''') + ''''),
            '/*BurstCriteria_EmailContact*/','''' + Replace(Rtrim(isnull(D.Field11,'')),'''','''''') + ''''),
            '/*BurstCriteria_EmployerName*/','''' + Replace(Rtrim(isnull(D.Field6,'')),'''','''''') + '''') as SQL,

		MFC.ProcessOrder,
		0 as UseStandard,
		MFC.SortFile,
		MFC.MapFileTypesID,
		MFC.ExcelSheetName,
		ISNULL( (SELECT 'Server=' + ServerName + ';Database=' + DatabaseName + ';Trusted_Connection=yes;'
					FROM mapServerAddresses
					WHERE mapServerAddressesID = MFC.SourceServerID), '') as ConnectionString
	into #Output 
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		on MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join mapTables MT
		on MFF.mapTablesID = MT.mapTablesID

	Inner Join (Select mapJobID, Field3, Field6, Field11, Max(Field4) as DIV   
				From DataIOGeneric_1 
				Where mapJobID = @intJobsID
				And mapActionCode In ('N','C')	
				And mapErrorCode Is Null
				And isnull(Field11,'') <> ''
				And (mapRecordType in ('EE') 
					or (mapRecordType in ('PA') and len(Rtrim(isnull(Field11,''))) > 0))

				Group by mapJobID, Field3, Field6, Field11) D
		On	D.mapJobID = MFC.mapJobsID 

	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP

	Select 
		FileDirectory,
		FileName,
		ParentFileFormatsID,
		mapFileFormatsID,
		800000 + ROW_NUMBER() OVER(ORDER BY FileName ASC) AS RowNumber,
		TableName,
		UseSQL,	
		SQL,	
		ProcessOrder,	
		UseStandard,
		SortFile,	
		MapFileTypesID,
		ExcelSheetName,
		ConnectionString
	From #Output

	Drop table #Output

End
GO
DBA.StageTODBO
GO