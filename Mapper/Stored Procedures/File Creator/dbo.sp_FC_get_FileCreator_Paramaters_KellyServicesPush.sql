Create Procedure stage.sp_FC_get_FileCreator_Paramaters_KellyServicesPush
(
	@intJobsID int,
	@BurstSP VarChar (max)
)

As
Begin

	declare @BranchNumbers table (
	Branch varchar(10),
	EmailAddress varchar(1000)
	)

	insert into @BranchNumbers
	select distinct rtrim(Data.Field40),
		rtrim(c.Field2)
	from dataioGeneric Data
		inner join mapJobDataConfig c
			on Data.mapJobID = c.mapJobID
				and c.mapJobDataConfigDetailID = 314
				and c.field3 = Data.Field40	
	where Data.mapjobid = @intJobsID
	and Data.mapDirectionFlag = 0 
	And Data.mapErrorCode Is Null 
	and isnull(Data.Field40,'Branch #') != 'Branch #'


	declare @BranchNumbersSummary table (
	Branch varchar(max),
	EmailAddress varchar(1000)
	)

	insert into @BranchNumbersSummary
	select stuff((select ',''' + rtrim(B2.Branch)  + ''''
					from @BranchNumbers B2 
					where B2.EmailAddress = B.EmailAddress
					for xml path('')),1,1,'') as ValueList,
		EmailAddress
	from @BranchNumbers B
	group by B.EmailAddress


	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'') + '_' + EmailAddress + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		
		0 as RowNumber,

		MT.TableName,
		MFC.UseSQL,

		Replace (MFC.SQLStatement,'/*BurstCriteria*/',' and (Field40 in ( ' + Branch + ' ) or Field39 <= 4) ') as SQLStatement,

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

	Inner Join @BranchNumbersSummary B
		on 1=1
	Where	mapJobsID = @intJobsID
		And	MFC.mapFileCreatorStandardID IS NULL
		And	MFC.mapFileFormatsID IS NOT NULL
		And	ISNULL(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP

	union

	Select Distinct
		MFC.FileDirectory,
		ISNULL(MFC.FileNamePrefix,'') + ISNULL(MFC.FileName,'')  + ISNULL(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		
		0 as RowNumber,

		MT.TableName,
		MFC.UseSQL,

		MFC.SQLStatement,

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
		SQLStatement,	
		ProcessOrder,	
		UseStandard,
		SortFile,	
		MapFileTypesID,
		ExcelSheetName,
		ConnectionString
	From #Output


End
Go

Exec dba.StageToDBO
Go
