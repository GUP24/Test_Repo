Create Procedure stage.sp_FC_get_FileCreator_Paramaters_KellyServicesCertDetail_230
(
	@intJobsID int,
	@BurstSP VarChar (max)
)

As Begin

	declare @intClientID			int
	declare @JobDataConfigDetailID	int

	select @intClientID = mapEmployersID
	from mapjobs
	where mapjobsid = @intJobsID

	Select @JobDataConfigDetailID = Cast(Value as int)
	From mapJobsRegistry
	Where	MapJobsID = @intJobsID
		and KeyValue = 'JobDataConfigDetailID'


	Declare @BranchNumbers Table (
		Branch varchar(10),
		EmailAddress varchar(1000))

	Declare @BranchNumbersSummary Table (
		Branch varchar(max),
		EmailAddress varchar(1000))

	Insert Into @BranchNumbers
	Select Distinct
		RTrim (C.Field3),
		RTrim (C.Field2)
	From DataIOGenericFMLA_230 D
	Inner Join mapJobDataConfig C
		On	C.mapJobID = @intJobsID
		And C.mapJobDataConfigDetailID = @JobDataConfigDetailID
		And C.Field3 = D.Field9
	Where
		D.mapJobID = @intJobsID
	And	D.mapErrorCode IS NULL

	Insert Into @BranchNumbersSummary
	Select
		Stuff((Select ',''' + Rtrim(B2.Branch) + '''' From @BranchNumbers B2 Where B2.EmailAddress = B.EmailAddress For XML Path('')),1,1,'') as ValueList,
		EmailAddress
	From @BranchNumbers B
	Group by B.EmailAddress

	Select Distinct
		MFC.FileDirectory,
		IsNull(MFC.FileNamePrefix,'') + IsNull(MFC.FileName,'') + '_' + EmailAddress + IsNull(MFC.FileNameSuffix,'') as FileName,
		MFC.ParentFileFormatsID,
		MFC.mapFileFormatsID,
		0 as RowNumber,
		MT.TableName,
		MFC.UseSQL,
		Replace (MFC.SQLStatement,'/*BurstCriteria*/',' and Field9 in ( ' + Branch + ' )') as SQLStatement,
		MFC.ProcessOrder,
		0 as UseStandard,
		MFC.SortFile,
		MFC.MapFileTypesID,
		MFC.ExcelSheetName,
		IsNull ( (Select 'Server=' + ServerName + ';Database=' + DatabaseName + ';Trusted_Connection=yes;' From mapServerAddresses Where mapServerAddressesID = MFC.SourceServerID), '') as ConnectionString
	Into #Output
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		On MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join mapTables MT
		On MFF.mapTablesID = MT.mapTablesID
	Inner Join @BranchNumbersSummary B
		On 1=1
	Where mapJobsID = @intJobsID
		And MFC.mapFileCreatorStandardID IS NULL
		And MFC.mapFileFormatsID IS NOT NULL
		And IsNull(MFC.[ActiveFileCreatorStep],0) = 1
		And MFC.BurstSP = @BurstSP

	Union

	Select Distinct
		MFC.FileDirectory,
		IsNull(MFC.FileNamePrefix,'') + IsNull(MFC.FileName,'') + IsNull(MFC.FileNameSuffix,'') as FileName,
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
		IsNull ( (SELECT 'Server=' + ServerName + ';Database=' + DatabaseName + ';Trusted_Connection=yes;' From mapServerAddresses Where mapServerAddressesID = MFC.SourceServerID), '') as ConnectionString
	From mapFileCreator MFC
	Inner Join mapFieldFormats MFF
		On MFC.mapFileFormatsID = MFF.mapFileFormatsID
	Inner Join mapTables MT
		On MFF.mapTablesID = MT.mapTablesID
	Where mapJobsID = @intJobsID
		And MFC.mapFileCreatorStandardID IS NULL
		And MFC.mapFileFormatsID IS NOT NULL
		And IsNull(MFC.[ActiveFileCreatorStep],0) = 1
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


	Drop Table #Output

End
Go


Exec dba.StageToDBO
Go
