Create Procedure stage.sp_TCS_JobLogic_Costco_DLList
						(
							@intClientID		as int,
							@intJobID			as int,
							@intSystemID		as int,
							@intJobRunLogID		as int,
							@intTestMode		as int,
							@intAuditMode		as int,
							@intTrackChanges	as int
						)


As
Begin

	/******************************************************************
	Purpose	:	This Proc will run job-specific logic for Costco DL Listing

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	14-May-2018

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varStoredProc			varchar(200)
	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)  
	Declare @RunDate				DateTime
	Declare	@sRunDate				VarChar(8)
	Declare	@iRunLogId				Int
	Declare @key					varchar(30)  
	Declare @RecCount				Int;

	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 20035
		SET		@intJobID 			= 5802
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varStoredProc	= OBJECT_NAME(@@PROCID)

		/******************************************************************
		 Write Detail Rcords
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Rcords'

		Insert Into DataIOGeneric (
			mapJobID,
			mapJobRunLogID,
			mapDirectionFlag,
			mapSystemID,
			mapClientID,
			mapRecordType,
			mapActionCode,
			mapErrorCode,
			KeyField1,
			KeyField2,
			KeyField3,
			Field1,
			Field2,
			Field3,
			Field4)
		Select
			@intJobID,																															-- mapJobID
			@intJobRunLogID,																													-- mapJobRunLogID
			0,																																	-- mapDirectionFlag
			@intSystemID,																														-- mapSystemID
			@intClientID,																														-- mapClientID
			'DT',																																-- mapRecordType
			Null,																																-- mapActionCode
			Null,																																-- mapErrorCode
			Field1,																																-- KeyField1
			Field8,																																-- KeyField2
			Field9,																																-- KeyField3
			Field5,
			Field6,
			Case Field8
				When 500 Then 'DLCostcoPayroll' + Right (Field9,4)  + '@unum.com'
				Else 'DLCostcoManager' + Right (Field9,4)  + '@unum.com'
			End,
			Case Field10
				When 'A' Then 'Add -  Email Address to DL'
				When 'C' Then 'Change - Email address from All DL''s Associated with this Email Address (maybe associated with more than the DL number listed)'
				When 'R' Then 'Remove - Email Address From DL'
				When 'T' Then 'Terminate - Remove Email from All DL''s Associated with this Email Address (maybe associated with more than the DL number listed)'
				When 'F' Then 'Full'
			End
		From DataIOGeneric
		where mapjobid = @intJobID
--		And Field8 In (500,2000, 2027, 3027)

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		Error out Full records
		*******************************************************************/
		Set @varLogMsg = 'Error out Full records'

		Update DIO
			Set mapErrorCode = 99,
				Field50 = @varLogMsg
		From DataIOGeneric DIO
		Where DIO.mapJobID = @intJobID
			And DIO.mapRecordType = 'DT'
			And DIO.mapDirectionFlag = 0
			And DIO.mapErrorCode Is Null
			And DIO.Field4 = 'FULL'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
		 Select @varSPName = OBJECT_NAME(@@PROCID)
		 
		 -- Store the Error Message in the var 
		 Select @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER() as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE() as varchar) 
		 
		 --This will Raise the Error with the SP Name :: Error Message Set Above 
		 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'') 
		 
		 /************************************************************************* 
		 Log Error and Conclude Job Logging to mapDataProcessorMonitor 
		 *************************************************************************/ 
		 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0,0 
		 
		 RaisError(@varMessage, 16, 1) 
	End Catch

End
Go

Exec dba.StageToDBO
Go