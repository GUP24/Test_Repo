Create Procedure stage.sp_DataIO_Purge_Per_Job (@IntJobID Int)

As Begin

/******************************************************************
Purpose : This Proc will clear the DataIO tables per mapJobID.

Inputs : JobID

Returns : None

Authors : Bobby Viall 08/19/2010

History : 
	Jeremy Gannaway 11/08/2010
		-Added DataIOTCS Tables
		-Added DataIOGeneric Table
	Jeremy Gannaway 12/20/2010
		-Added DataIO Tables (bas)
	Jeremy Gannaway 02/16/2010
		-Added DataIOPolicyDivision
	G Finn 02/24/2010
		-Added DataIOGeneric_TCSClaimsandPayments
	G Finn 03/03/2010
		-Added DataIOGeneric_1,DataIOGeneric_2,DataIOGeneric_3,DataIOGeneric_4
	Bobby Viall 03/14/2011
		-Added DataIOESO
	Bobby Viall 04/06/2011
		-Added DataIOMemberCustomBenefit, DataIOMemberCustomDemographic, DataIOMemberCustomEmployment, DataIOMemberCustomHR
	Bobby Viall 04/18/2011
		-Added DataIOClientBusinessUnit, DataIOClientRegion
	Bobby Viall 04/18/2011
		-Replaced explicit DELETE statements with temp table and loop
	Jeremy Gannaway 06/02/2011
		-Added OR mapTableTypeID = 15 to the table Selection query to
		include tables that don't follow the DataIO naming convention
		but still need to be purged for BATL jobs
	Gaye Finn 12/11/2012
		-Modified to limit locking errors (Try/Catch Blocks added). Added additional logging
	Richard W Collins 2/12/2014
		QC #189419
		-Added logic to call sp_DataIO_Copy_dsDataIO_to_DataIO_All to move test dataSets Into DataIO tables
		under the conditions that we are in a Mapper DEV or Acceptance environment AND there is a Job RegisTry
		key USetestDataSet = x Where x is the mapDataSetID of the dataSet to copy.
		Jeremy Gannaway 03/05/2014 QC# 190434
		-Added code to get tables From the fn_get_mapTablesToPurge function
		-Formatted code

	Seamus Cunningham 03/10/2014 -- See QC-190434
		- Add a check to see if the table has data for the job before Trying to purge the table
		- If data is found then purge the table
		- Update Comments to LogDataProcessorState

	Jeremy Gannaway 04/11/2014 -- QC# 190434
		- Added code to log record counts in mapJobTableCommandLog

	Sean Macklin	29-Nov-2019
		- Added logging to reTry Catch
		- Added Run Log Id to logging

	Larry Huse - 1/6/2020
		- Added with (updlock) to exists and delete statements and begin/commit transaction.

Notes:
	-- Exec DBA.StageToDBO
*******************************************************************/

	Declare @IntError Int
	Declare @varMessage VarChar(2000)
	Declare @varSPName VarChar(100)
	Declare @varLogMsg VarChar(255)

	Declare @varSQL VarChar(8000)
	Declare @recordCount Int
	Declare @recordPosition Int
	Declare @varTableName VarChar(100)

	Declare @IntJobRunLogID Int
	Declare @IntClientID Int

	Begin Try

		Set @varSPName = 'sp_DataIO_Purge_Per_Job'
		Set @varLogMsg = 'Starting ' + @varSPName
		Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

		Set @IntJobRunLogID = IsNull (@IntJobRunLogID,-1)
		Set @varLogMsg = 'Begin: ' + @varSPName

		/**************************************************************
		Get Job Log Id
		**************************************************************/
		Select @IntClientID = mapEmployersID
		From mapJobs
		Where mapJobsID = @IntJobID

		Exec sp_mapGetDBRegValue @IntClientID,
								@IntJobID,
								'CurrentJobRunLogID',
								@IntJobRunLogID OUTPUT


		/**************************************************************
		Get Tables To Purge
		**************************************************************/
		Create Table #tmpTables (recordPosition Int Identity(1,1), TableName VarChar(100), CustomTablesDefined Bit)

		Insert Into #tmpTables
		Select
			TableName,
			CustomTablesDefined
		From fn_get_mapTablesToPurge(@IntJobID) T
		Order By TableName

		begin transaction 
			/**************************************************************
			Loop through all the tables and clear them at the mapJobId level
			**************************************************************/
			Select @recordCount = count(*), @recordPosition = 1 From #tmpTables

			Declare @sSQL NVarChar(max)
			Declare @HasRecords Int
			Declare @CountingRecords Bit = 0

			While (@recordPosition <= @recordCount)
			Begin
				Select @varTableName = TableName
				From #tmpTables
				Where recordPosition = @recordPosition

				Set @CountingRecords = 1
				Set @HasRecords = 0
				Set @sSQL = 'Select @HasRecords = 1 Where Exists (Select top 1 mapJobId From ' + @varTableName + ' with (updlock) Where mapJobId = ' +Cast (@IntJobID As VarChar) + ')'
				Exec sp_Executesql
						@sSQL,
						N'@HasRecords Int Output',
						@HasRecords Output
				Set @CountingRecords = 0

				IF @HasRecords = 1
				Begin
					Set @varLogMsg = 'Starting Purging for table: ' + @varTableName
					Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

					Set @varSQL = 'Delete From ' + @varTableName + ' with (updlock) Where mapJobId = ' + CAST(@IntJobID as VarChar)

					Exec (@varSQL)

					Set @varLogMsg = 'Complete Purging for table: ' + @varTableName + ' - ' + Cast(@@ROWCOUNT As VarChar)
					Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1

				End
				Set @recordPosition = @recordPosition + 1
			End

		commit transaction

		Drop Table #tmpTables

		/**************************************************************
		QC #189419
		Call copy From dsTables to dsDataIO tables for all test data Sets
		when the job is run From DEV or ACC Mapper

		**************************************************************/
		Declare @varKeyValue as VarChar(255)
		Declare @IntDataSetID as Int

		-- Retrieve the Mapper Environment Variable
		Exec sp_dp_GetDataProcessorRegisTryKeyValue -1, 'DP_Environment', @varKeyValue OUTPUT

		-- IF we are in DEV or ACC then allow mapDataSet Retrivial
		IF(@varKeyValue = 'DEV' OR @varKeyValue = 'ACC')
		Begin
		-- Determine if the mapDataSetID Job RegisTry Key is Set
		Exec sp_mapGetDBRegValue @IntClientID, @IntJobID, 'mapDataSetID',@varKeyValue OUTPUT

		If (@varKeyValue Is Not Null and IsNumeric(@varKeyValue) = 1)
		Begin
		Set @IntDataSetID = CAST(@varKeyValue as Int)

		Exec sp_dsDataIO_Copy_From_DataIO_All @IntClientID, @IntJobID, @IntDataSetID
		END

		END

		Exec sp_delete_Inbound_Working_Tables @IntClientID , @IntJobID

		Set @varLogMsg = 'Complete: ' + @varSPName
		Exec sp_dp_LogDataProcessorState @IntJobID, @IntJobRunLogID, 0, @varSPName , @varLogMsg, 1, -1
	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 If @CountingRecords = 1
		 Begin
			 Set @varMessage = 'FAILED: Counting records for table ' + @varTableName + ' Where mapJobId = ' + CAST(@IntJobID as VarChar)
			 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 End

		 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
		 RaisError(@varMessage, 16, 1) 
	End Catch


End
Go
Exec dba.stagetodbo
Go
