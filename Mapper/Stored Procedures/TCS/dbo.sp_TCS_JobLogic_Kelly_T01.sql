Create Procedure stage.sp_TCS_JobLogic_Kelly_T01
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
	Purpose	:	This Proc will run job-specific logic for MSKCC

	Inputs	:	ClientID
				JobID
				TestMode
				AuditMode
				TrackChanges
			
	Returns	:	None

	Authors	:	Sean Macklin	16-Dec-2013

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

		Set 	@intClientID		= 22043
		SET		@intJobID 			= 2678
		SET		@intJobRunLogID		= -1
		SET		@intTestMode 		= 1
		SET		@intAuditMode		= 0
		SET		@intTrackChanges	= 0
	*/

	Begin Try

		Set @varStoredProc	= OBJECT_NAME(@@PROCID)


		/******************************************************************
		Build Temp Table
		*******************************************************************/	
		Set @varLogMsg = 'Build Temp Table'

		Create Table #Tmp (
			Field3 VarChar (255),
			Field41 VarChar (255),
			Field42 VarChar (255),
			Field21 VarChar (255))

		Insert Into #Tmp (
			Field3,
			Field41,
			Field42,
			Field21)

		Select
			Field3,
			Field41,
			Field42,
			Convert (VarChar,Cast (Field21 As Date),101)
		From DataIOGeneric_200
		Where	mapjobid = 6987
			And	(Field41 Is Not Null or Field42 Is Not Null)
			And Field3 <> 'EE_SSN'
		Union 

		Select
			Field3,
			Field53,
			Field54,
			Convert (VarChar,Cast (Field24 As Date),101)
		From DataIOGeneric_300
		Where	mapjobid = 6987
			And	(Field53 Is Not Null or Field54 Is Not Null)
			And Field3 <> 'EE_SSN'

		Select
			Field3,
			Max (Field41) As Field41,
			Max (Field42) As Field42,
			Max (Field21) As Field21
		Into #TmpDataIO
		From #Tmp
		Group By Field3

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))

		Create Unique Index TmpDataIO_Idx On #TmpDataIO (
			Field3 Asc)

		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		  Insert New Employees
		*******************************************************************/	
		Set @varLogMsg = 'Insert New Employees'

		Insert Into carKellyBranches (
			EESSN,
			Branch,
			Customer,
			EETermDT)
		Select
			Field3, 
			Field41, 
			Field42,
			Field21
		From #TmpDataIO D
		Left Join carKellyBranches Car
			On Car.EESSN = D.Field3
		Where Car.EESSN Is Null

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/******************************************************************
		  Update Changed Employees
		*******************************************************************/	
		Set @varLogMsg = 'Update Changed Employees'

		Update Car
			Set Branch = Field41,
				Customer = Field42,
				EETermDT = Field21
		From carKellyBranches Car
		Inner Join #TmpDataIO D
			On D.Field3 = Car.EESSN
			And (	IsNull (Car.Branch,'') <>IsNull (D.Field41,'')
				 or IsNull (Car.Customer,'') <> IsNull (D.Field42,'')
				 or IsNull (Car.EETermDT,'') <> IsNull (D.Field21,''))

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