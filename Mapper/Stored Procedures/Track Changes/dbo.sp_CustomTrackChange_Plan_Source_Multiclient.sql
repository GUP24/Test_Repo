Create Procedure stage.sp_CustomTrackChange_Plan_Source_Multiclient (
	@intClientID		as int,
	@intJobID			as int,
	@intJobRunLogID		as int,
	@intTestMode		as int,
	@intAuditMode		as int,
	@intTrackChanges	as int)

As Begin

/******************************************************************
Purpose :

Returns : None

Authors : Sean Macklin	03-Dec-2015	QC# 203589

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
	Declare @varMessage		varchar(200)
	Declare @varCount		Int
	Declare @RunDate		DateTime
	Declare	@sRunDate		VarChar(8)

	/*
	 DECLARE @intClientID		int
	 DECLARE @intJobID			int
	 DECLARE @intJobRunLogID	int
	 DECLARE @intTestMode		int
	 DECLARE @intAuditMode		int
	 DECLARE @intTrackChanges	int

	 SET  @intClientID		= 22054
	 SET  @intJobID			= 3060
	 SET  @intJobRunLogID	= -1
	 SET  @intTestMode		= 0
	 SET  @intAuditMode		= 0
	 SET  @intTrackChanges	= 1
	*/

	Set @varStoredProc = 'sp_CustomTrackChange_Plan_Source_Multiclient'

	Begin Try
		/*************************************************************************
		Error out reported spouse terminations
		*************************************************************************/	
		Set  @varLogMsg = 'Error out reported spouse terminations'

		Update DIO
			Set mapErrorCode = '99'
		From DataIOGenericPlanSource DIO
		Inner join ArchiveDataIOGenericPlanSource A
			On	A.mapJobId = DIO.mapJobId
			And	A.KeyField1 = DIO.KeyField1
			And	A.KeyField2 = DIO.KeyField2
			And	A.KeyField3 = DIO.KeyField3
		Where	DIO.mapJobID = @intJobID 
			And DIO.Field12 Is Not Null
			And A.Field12 Is Not Null
			And DIO.Field16 = 'SP'
			
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set ClientID From Archive when ClientID is blank
		*************************************************************************/	
		Set  @varLogMsg = 'Set ClientID From Archive when ClientID is blank'

		Update DIO
			Set DIO.Field4 = A.Field4
		From DataIOGenericPlanSource DIO
		Inner join ArchiveDataIOGenericPlanSourceHistory A
			On	A.mapJobId = DIO.mapJobId
			And	A.KeyField1 = DIO.KeyField1
			And	A.KeyField2 = DIO.KeyField2
			And	A.KeyField3 = DIO.KeyField3
			And A.Field4 Is Not Null
			And A.mapArchiveBeginDate = (Select Max (A2.mapArchiveBeginDate)
			From ArchiveDataIOGenericPlanSourceHistory A2
			Where	A2.mapJobId = A.mapJobId
				And	A2.KeyField1 = A.KeyField1
				And	A2.KeyField2 = A.KeyField2
				And	A2.KeyField3 = A.KeyField3
				And A2.Field4 Is Not Null)
		Where	DIO.mapJobID = @intJobID 
			And DIO.Field4 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Create record for blank files
		*************************************************************************/	
		Set  @varLogMsg = 'Create record for blank files'

		Insert Into DataIOGenericPlanSource (
			mapJobID, 
			mapJobRunLogID, 
			mapDirectionFlag, 
			mapSystemID, 
			mapClientID, 
			mapRecordType, 
			KeyField1, 
			KeyField2, 
			KeyField3, 
			Field1, 
			Field4)
		Select Distinct
			@intJobID, 
			@intJobRunLogID, 
			0, 
			3, 
			@intClientID, 
			'D', 
			'XXXXXXXXX', 
			'XXXXXXXXX', 
			C.Field2, 
			'XXXXXXXXX', 
			C.Field2
		From mapJobVBGroup G
		Inner Join mapJobDataConfig c
			On	c.mapJobid = G.mapJobId
			And c.ActiveConfiguration = 1
		Inner Join mapJobDataConfigDetail cd
			On	c.mapJobDataConfigDetailId = cd.mapJobDataConfigDetailId
			And	c.mapJobID = cd.mapJobId
			And cd.DisplayName = 'Division Mapping'
 		Where	G.mapJobID = @intJobID
			And Not Exists (Select *
							From DataIOGenericPlanSource DIO 
							Where	DIO.mapJobID = G.mapJobID
								And DIO.mapErrorCode Is Null
								And isnull(DIO.Field4,'') = isnull(c.Field2,'')
								And DIO.mapDirectionFlag = 0)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
	   --Get the SP Name
	   SELECT @varSPName = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   Select @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RAISERROR(@varMessage, 16, 1)
	End Catch
End

go
dba.stagetodbo
go
