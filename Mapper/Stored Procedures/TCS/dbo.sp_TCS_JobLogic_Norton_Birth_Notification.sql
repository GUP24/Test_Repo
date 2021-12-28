Create Procedure stage.sp_TCS_JobLogic_Norton_Birth_Notification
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
	Purpose	:	This Proc will run job-specific logic for the Norton Birth/Adoption Notification report

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	20-Sep-2021 

	History	:	

	Notes	:		

	*******************************************************************/

	Declare	@intError				int
	Declare	@varMessage				varchar(255)
	Declare	@varSPName				varchar(50)

	Declare @varLogMsg				varchar(500)
	Declare @vcRegValue				varchar(255)  
	Declare @dRunDate				Date
	Declare	@sRunDate				VarChar(8)
	Declare @RecCount				Int
	Declare @iRunLogId				Int

	/*
		Declare	@intClientID		int
		Declare	@intJobID			int
		Declare	@intJobRunLogID		int
		Declare	@intTestMode		int
		Declare	@intAuditMode		int
		Declare	@intTrackChanges	int

		Set 	@intClientID		= 22043
		SET		@intJobID 			= 2678
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varSPName	= OBJECT_NAME(@@PROCID)

		/******************************************************************
		Write Detail Records
		*******************************************************************/
		Set @varLogMsg = 'Write Detail Records'

		Insert Into DataIOGenericFMLA (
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
			Field4,
			Field5)
		Select Distinct
			@intJobID,														-- mapJobID
			@intJobRunLogID,												-- mapJobRunLogID
			0,																-- mapDirectionFlag
			@intSystemID,													-- mapSystemID
			@intClientID,													-- mapClientID
			'DT',															-- mapRecordType
			NULL,															-- mapActionCode
			NULL,															-- mapErrorCode
			Ev.EmployeePartyID,												-- KeyField1
			Ev.EventId,														-- KeyField2
			Ev.EventId,														-- KeyField3
			Emp.FirstName,													-- First Name
			Emp.LastName,													-- Last Name
			Emp.EmployeeId,													-- EE ID #
			RL.LongDescription,												-- Leave Reason
			Case
				When RL.LongDescription = 'Adoption' Then Convert (Varchar,Ev.ActualPlacementDate,101)	
				Else Convert (Varchar,Ev.ActualDeliveryDate,101)
			End																-- Actual Delivery/Placement Date
		From DataIOFMLEvent Ev
				Inner Join DataIOFMLEmployee Emp
					On	Emp.mapJobID = Ev.mapJobID
					And Emp.PartyId = Ev.EmployeePartyID
				Inner Join DataIOFMLRefReasonForLeave RL
					On	RL.mapJobId = Ev.mapJobId
					And RL.Id = Ev.ReasonForLeaveId
		where  Ev.mapJobId=  @intJobID
			And RL.LongDescription In ('Pregnancy Related','Newborn Mother','Newborn Paternity','Adoption')
			And Case
					When RL.LongDescription = 'Adoption' Then Convert (Varchar,Ev.ActualPlacementDate,101)	
					Else Convert (Varchar,Ev.ActualDeliveryDate,101)
			End Is Not Null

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

Exec dba.StageTodbo
Go
