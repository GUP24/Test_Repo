Create Procedure [dbo].[sp_get_mapFileCreator_Excel]
	@iEmpID	int,
	@iJobID	int

As Begin

	Set NoCount On

	Declare @iTableCount int
	Declare @iRecordPosition int = 1
	Declare @BurstSP Varchar (max)

	Declare @TmpSP Table (
			Id Int Identity (1,1),
			BurstSP VarChar (max))

	Declare @TmpFC Table (
			FileDirectory VarChar (Max),
			FileName VarChar (Max),
			ParentFileFormatsID Int,
			mapFileFormatsID Int,
			EncryptFile  VarChar (Max),
			TableName VarChar (Max),
			UseSQL Bit,
			SQLStatement VarChar (Max),
			ProcessOrder Int,
			UseStandard Bit,
			SortFile Bit,
			MapFileTypesID Int ,
			ExcelSheetName  VarChar (Max),
			ConnectionString  VarChar (Max),
			BurstSP VarChar (max))

	If Exists (Select * From mapFileCreator Where mapEmployersID = @iEmpID AND mapJobsID = @iJobID And BurstSP Is Not Null)
	Begin
		Insert Into @TmpSP (BurstSP)
		Select BurstSP 
		From mapFileCreator 
		Where	mapjobsid = @iJobID
			And BurstSP Is Not Null

		Set @iTableCount = @@RowCount
		Set @iRecordPosition =1

		While (@iRecordPosition <= @iTableCount)
		Begin
			Select @BurstSP = BurstSP From @TmpSP Where ID = @iRecordPosition
			Set @iRecordPosition = @iRecordPosition+1
			Insert Into @TmpFC (FileDirectory,
								FileName,
								ParentFileFormatsID,
								mapFileFormatsID,
								EncryptFile,
								TableName,
								UseSQL,
								SQLStatement,
								ProcessOrder,
								UseStandard,
								SortFile,
								MapFileTypesID,
								ExcelSheetName,
								ConnectionString)
			Exec @BurstSP @iJobID, @BurstSP
			Update @TmpFC
				Set BurstSP = @BurstSP
			Where BurstSP Is Null
		End

		Select Distinct
			FC.mapFileCreatorID,
			FC.mapEmployersID,
			FC.mapJobsID,
			FC.mapFileFormatsID,
			FC.ProcessOrder,
			T.FileDirectory,
			Null As FileNamePrefix,
			T.FileName,
			Null As FileNameSuffix,
			FC.SQLStatement,
			FC.UseSQL,
			FC.ParentFileFormatsID,
			FC.ChapterNames,
			FC.mapFileTypesID,
			FC.ArchiveFile,
			FC.EncryptFile,
			FC.mapJobsEncryptionTypeID,
			FC.mapJobsFTPID,
			FC.mapDelimTypesID,
			FC.PrintHeader,
			FC.mapFileCreatorStandardID,
			FC.EOLDelimTypesID,
			FC.ActiveFileCreatorStep,
			FC.DataChangeDate,
			FC.AuditLogonID,
			FC.SortFile,
			FC.ExcelSheetName,
			FC.SourceServerID,
			FC.BurstSP
		From mapFileCreator FC
		Inner Join @TmpFC T
			On T.ProcessORder = FC.ProcessOrder
			And	T.BurstSP = FC.BurstSP
		Where	FC.mapEmployersID = @iEmpID
			And	FC.mapJobsID = @iJobID

		Union

		Select	*
		From mapFileCreator
		Where	mapEmployersID = @iEmpID
			And	mapJobsID = @iJobID
			And BurstSP Is Null

	End
	Else
	Begin
		Select	*
		From mapFileCreator
		Where	mapEmployersID = @iEmpID
			And	mapJobsID = @iJobID
			And	IsNull(ActiveFileCreatorStep,0) = 1
	End

	Return

End

go
dba.stagetodbo
go
