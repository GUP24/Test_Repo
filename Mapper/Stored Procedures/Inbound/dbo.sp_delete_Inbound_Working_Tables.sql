Create Procedure STAGE.sp_delete_Inbound_Working_Tables( 
	@intmapEmployersID  AS int,
	@intmapJobsID AS int,
	@intPrintSQLOnly AS int = 0)

As Begin

/******************************************************************
Purpose : To DELETE working tables used in the inbound process

Inputs : EmployersID @intmapEmployersID 
JobID @intmapJobsID

Returns : None

Authors : Hung Bui Created 04/26/2002

Thuy Bui Modified 07/09/2004
Added FAST_FORWARD to cursor creation

Richard Collins Modified 08/23/2005
Added Error Handling and Comment Block
Added Debug Print parameter
Replaced TRUNC. with Delete TD #4018

Richard Collins Modified 07/22/2008
Replaced logic to use TableTypes 3,5

Richard Collins Modified 02/07/2009
Replaced logic to use InboundWorkingTable flag

Jeremy Gannaway Modified 11/12/2010
Added logic to add where clauses to dynamic sql
in case multiple jobs are running concurrently.

Sean Macklin Modified 15/08/2017
Added logic to add where clauses to dynamic sql

Sean Macklin Modified 02/07/2018
Added logic to check for data before deleting data and to log action.

Notes:

Sample:

Declare @intmapEmployersID  int
Declare @intmapJobsID int
Set @intmapEmployersID  = xx
Set @intmapJobsID = xxx


exec sp_delete_Inbound_Working_Tables @intEmployersID, @intJobsID
*******************************************************************/

	/*
	Declare @intmapEmployersID  int
	Declare @intmapJobsID int
	Set @intmapEmployersID  = xx
	Set @intmapJobsID = xxx
	*/

	Declare @intError int
	Declare @varLogMsg varchar(1000)
	Declare @varSPName varchar(255)
	Declare @intJobRunLogID int
	Declare @sSQL NVarChar(max)

	Set NoCount On

	Declare @vcTableName varchar(255)
	Declare @vcArchiveTable varchar(255)
	Declare @vcSQL Nvarchar(4000)
	Declare @vcCountSQL Nvarchar(4000)
	Declare @HasRecords int

	Begin Try

		Select @varSPName = OBJECT_NAME(@@PROCID)

		Exec sp_mapGetDBRegValue @intmapEmployersID ,
								 @intmapJobsID,
								'CurrentJobRunLogID',
								@intJobRunLogID Output

		Set @varLogMsg = 'Begin: ' + @varSPName
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1
	
		Declare Csr_TableNames Cursor Fast_Forward For

		Select
			mt.TableName,
			mt.ArchiveTableName
		From mapTables mt
		Inner Join mapTableTypes mtt
			On	mtt.mapTableTypeID = mt.mapTableTypeID
		Where mtt.InboundWorkingTable = 1

		Open Csr_TableNames

		Fetch Next From Csr_TableNames Into @vcTableName, @vcArchiveTable

		While (@@fetch_status <> -1)
		Begin
			If (@@fetch_status <> -2)
			Begin
				If(IsNull (@vcTableName,'') != '')
				Begin
					
					Set @vcSQL = N'Delete From ' + @vcTableName
					Set @vcCountSQL = N'Select @HasRecords = Count (*) From ' + @vcTableName
					If Exists (Select COLUMN_NAME From INFORMATION_SCHEMA.Columns Where	TABLE_NAME = @vcTableName And COLUMN_NAME In ('mapJobsID')) Begin
						Set @vcSQL = @vcSQL + ' Where mapJobsID = ' + Cast(@intmapJobsID as nvarchar)
						Set @vcCountSQL = @vcCountSQL + ' Where mapJobsID = ' + Cast(@intmapJobsID as nvarchar)
					End
					Else If Exists (Select COLUMN_NAME From INFORMATION_SCHEMA.Columns Where TABLE_NAME = @vcTableName And COLUMN_NAME in ('EmployersID')) Begin
						Set @vcSQL = @vcSQL + ' Where EmployersID = ' + Cast(@intmapEmployersID  as nvarchar)
						Set @vcCountSQL = @vcCountSQL + ' Where EmployersID = ' + Cast(@intmapEmployersID  as nvarchar)
					End
					Else Begin
						Set @vcSQL = ' '
						Set @vcCountSQL = ' '
					End
					If (@intPrintSQLOnly = 1)
						Print(@vcSQL)
					Else Begin
						Set @HasRecords = 0
						Exec sp_executesql @vcCountSQL, N'@HasRecords Int Output', @HasRecords Output
						If @HasRecords > 0 Begin 
							Set @varLogMsg = 'Starting Purging for table: ' + @vcTableName
							Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1
	
							Exec sp_executesql @vcSQL

							Set @varLogMsg = 'Complete Purging for table: ' + @vcTableName + '(RowCount: ' + Cast(@@RowCount As VarChar) + ')'
							Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1
						End
					End
				End

				If(IsNull(@vcArchiveTable,'') != '')
				Begin
					Set @vcSQL = N'Delete From ' + @vcArchiveTable
					Set @vcCountSQL = N'Select @HasRecords = Count (*) From ' + @vcArchiveTable

					If Exists (Select COLUMN_NAME From INFORMATION_SCHEMA.Columns Where TABLE_NAME = @vcArchiveTable And COLUMN_NAME in ('mapJobsID')) Begin
						Set @vcSQL = @vcSQL + ' Where mapJobsID = ' + Cast(@intmapJobsID as nvarchar)
						Set @vcCountSQL = @vcCountSQL + ' Where mapJobsID = ' + Cast(@intmapJobsID as nvarchar)
					End
					Else If Exists (Select COLUMN_NAME From INFORMATION_SCHEMA.Columns Where TABLE_NAME = @vcArchiveTable And COLUMN_NAME in ('EmployersID')) Begin
						Set @vcSQL = @vcSQL + ' Where EmployersID = ' + Cast(@intmapEmployersID  as nvarchar)
						Set @vcCountSQL = @vcCountSQL + ' Where EmployersID = ' + Cast(@intmapEmployersID  as nvarchar)
					End
					Else Begin
						Set @vcSQL = ' '
						Set @vcCountSQL = ' '
					End

					If (@intPrintSQLOnly = 1)
					Print (@vcSQL)
					Else Begin
						Set @HasRecords = 0
						Exec sp_executesql @vcCountSQL, N'@HasRecords Int Output', @HasRecords Output
						If @HasRecords > 0 Begin 
							Set @varLogMsg = 'Starting Purging for table: ' + @vcArchiveTable
							Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

							Exec sp_executesql @vcSQL

							Set @varLogMsg = 'Complete Purging for table: ' + @vcArchiveTable + '(RowCount: ' + Cast(@@RowCount As VarChar) + ')'
							Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1
						End
					End
				End
			End
			Fetch Next From Csr_TableNames Into @vcTableName, @vcArchiveTable
		End

		Close Csr_TableNames
		DeAllocate Csr_TableNames


		-- Delete data in the BAFFInErrRecord table
		Set @vcSQL = N'Delete FROM BAFFInErrRecord WHERE mapJobsID = ' + Cast(@intmapJobsID as nvarchar)

		If (@intPrintSQLOnly = 1)
		Print (@vcSQL)
		Else
		Exec sp_executesql @vcSQL

		Set @varLogMsg = 'Complete: ' + @varSPName
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

	End Try

	Begin Catch
		Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		-- Store the Error Message in the var 
		Select @varLogMsg = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		--This will Raise the Error with the SP Name :: Error Message Set Above 
		Set @varLogMsg = @varSPName + ' :: ' + ISNULL(@varLogMsg,'') 
		 
		/************************************************************************* 
		Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		*************************************************************************/ 
		Exec sp_dp_LogDataProcessorState @intmapJobsID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0,0 
		 
		RaisError(@varLogMsg, 16, 1) 

	End Catch

End
Go

Exec dba.stagetodbo
go
