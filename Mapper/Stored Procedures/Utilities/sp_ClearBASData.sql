Create Procedure stage.sp_ClearBASData (@IntJobID Int)

As

Begin
	/******************************************************************
	Purpose :
	This Proc will delete BAS Data From the BAS Load Tables


	Inputs :

	Returns : None

	Authors : G Finn 02/01/2012

	History:

	Larry Huse - 1/6/2020
		- Added with (updlock) to exists and delete statements and begin/commit transaction.


	Notes:

	Example: EXECUTE sp_ClearBASData 1666
	*******************************************************************/

	Begin Try

		Declare @varMessage Varchar(255)
		Declare @varSPName Varchar(255)
		Declare @varSQL NVarChar(max)
		Declare @varLogMsg   varchar(255)

		Declare @iTableCount Int
		Declare @iRecordPosition Int
		Declare @varTableName Varchar(200)

		Declare @intJobRunLogID int
		Declare @intClientID int
		Declare @HasRecords Int

		Select @varSPName = OBJECT_NAME(@@PROCID)
		Set @varLogMsg = 'Starting ' + @varSPName
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Select @intClientID = mapEmployersID
		From mapJobs
		Where mapJobsID = @intJobID

		Exec sp_mapGetDBRegValue @intClientID,
								 @intJobID,
								 'CurrentJobRunLogID',
								 @intJobRunLogID Output

		Set @intJobRunLogID = IsNull (@intJobRunLogID,-1)

		Declare @BASTableList Table
		(
		ID Int Identity(1,1),
		TableName Varchar(200)
		)

		Insert Into @BASTableList

		Select Name From sys.Tables
		Where	TYPE = 'U'
			And (   Name Like 'bas%' 
				 or Name Like 'merPolicyDivisionMerlin%'
				 or Name Like 'tcs%'
				 or Name Like 'edm%')
			And Name <> 'TCSCustomReporting'

		Set @iTableCount = @@rowcount
		Set @iRecordPosition =1

--		begin transaction
			While (@iRecordPosition <= @iTableCount)
			Begin
				Select @varTableName = TableName
				From @BASTableList
				Where ID = @iRecordPosition

				Set @HasRecords = 0
				Set @varSQL = 'Select @HasRecords = 1 Where Exists (Select top 1 mapJobId From ' + @varTableName + ' with (updlock) Where mapJobId = ' +Cast (@IntJobID As VarChar) + ')'
				Exec sp_Executesql
						@varSQL,
						N'@HasRecords Int Output',
						@HasRecords Output

				IF @HasRecords = 1
				Begin
					Set  @varLogMsg = 'Starting Purging for table: ' + @varTableName
					Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

					Set @varSQL = 'Delete From ' + @varTableName + ' with (updlock) Where mapJobId = ' + CAST(@IntJobID AS Varchar)
					Exec (@varSQL)

					Set  @varLogMsg = 'Complete Purging for table: ' + @varTableName + ' - ' + Convert (VarChar, @@RowCount)
					Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
				End

				Set @iRecordPosition = @iRecordPosition+1


			End
--		commit transaction

		Set @varLogMsg = 'Finished ' + @varSPName
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

	End Try

	Begin Catch
		--Get the SP Name
		SELECT @varSPName = OBJECT_NAME(@@PROCID)

		-- Store the Error Message in the var
		Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as Varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as Varchar)

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0, 0

		RAISERROR(@varMessage, 16, 1)

	End Catch;
End

go
dba.stagetodbo
go
