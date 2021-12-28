 Create Procedure stage.sp_TCS_JobLogic_Costco_DL_Listing_Preprocess_Load
						(
							@intClientID		as int,
							@intJobID			as int
						)


As
Begin

	/******************************************************************
	Purpose	:	This Proc will run job-specific logic for Costco DL Listing Preprocess

	Inputs	:	JobID
			
	Returns	:	None

	Authors	:	Sean Macklin	16-Nov-2020

	History	:	

	Notes	:		

	*******************************************************************/

	Declare @intJobRunLogID			int
	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)
	Declare @vcRegValue				varChar (255)

	Declare @varLogMsg				varchar(500)

	/*
		Declare	@intJobID			int
		Declare @intClientID		int

		Set		@intClientID		= 20035
		Set		@intJobID 			= 7382
	*/

	Begin Try

		Set @varSPName	= OBJECT_NAME(@@PROCID)

		/******************************************************************
		Get RestoreArchiveFromLoadLogID
		*******************************************************************/
		Set @varLogMsg = 'Get CurrentJobRunLogID'

		Exec sp_mapGetDBRegValue @intClientID,
								@intJobID,
								'CurrentJobRunLogID',
								@vcRegValue OUTPUT

		If (@vcRegValue Is Null)
		Begin
			Set @intJobRunLogID = -1
		End
		Else
		Begin
			Set @intJobRunLogID  = Convert (Int, @vcRegValue)
		End

		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@intJobRunLogID)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Update Job Code
		*******************************************************************/
		Set @varLogMsg = 'Update Job Code'

		Update D
			Set Field7 = DC.Field3,
				Field8 = DC.Field2
		From DataIOGeneric D
		Inner Join mapJobDataConfig DC
			On DC.mapJobDataConfigDetailID = 340
			And	DC.mapJobID	= D.mapJobId
			And DC.ActiveConfiguration	= 1
			And DC.Field1 = D.Field8
		Where	D.mapJobId = @intJobId 
			And D.mapDirectionFlag = 1

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

		/******************************************************************
		Insert Into carCostcoDLListing
		*******************************************************************/
		Set @varLogMsg = 'Insert Into carCostcoDLListing'

		Insert Into carCostcoDLListing (
			mapJobId,
			EEID,
			UserFirstName,
			UserLastName,
			UserCostcoRegion,
			CurrentUserEmail,
			NewUserEmail,
			JobDescription,
			JobCode,
			Location,
			ActionNeeded)
		Select
			mapJobId,
			Replace (Field1,'"','') As 'EEID',
			Replace (Field2,'"','') As 'User First Name',
			Replace (Field3,'"','') As 'User Last Name',
			Replace (Field4,'"','') As 'User Costco Region',
			Replace (Field5,'"','') As 'Current User Email',
			Replace (Field6,'"','') As 'New User Email',
			Replace (Field7,'"','') As 'Job Description',
			Replace (Field8,'"','') As 'Job Code',
			Replace (Field9,'"','') As 'Location',
			Replace (Field10,'"','') As 'Action Needed'
		From DataIOGeneric
		where mapjobid = @intJobID
			And mapDirectionFlag = 1
			And (Replace (Field1,'"','') = 'EEID'
				or IsNumeric(Replace (Field1,'"','')) = 1)
		Order By mapRecordId

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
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

Exec dba.stagetodbo
Go