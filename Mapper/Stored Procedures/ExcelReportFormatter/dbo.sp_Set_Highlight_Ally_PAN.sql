Create Procedure stage.sp_Set_Highlight_Ally_PAN (@intClientID Int, @intJobID Int)

As Begin

/******************************************************************
Purpose :

Returns : None

Authors : Sean Macklin	29 August 2019

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @intJobRunLogID	Int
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

	Set @varStoredProc = OBJECT_NAME(@@PROCID)

	Begin Try
		/******************************************************************
		  Get CurrentJobRunLogID
		*******************************************************************/	
		Set @varLogMsg = 'CurrentJobRunLogID'	

		Exec sp_mapGetDBRegValue @intClientID, 
								@intJobID, 
								'CurrentJobRunLogID',
								@vcRegValue OUTPUT
									
		If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
		Begin
			Set @intJobRunLogID = -1
		End
		Else
		Begin
			Set @intJobRunLogID = Convert (Int, @vcRegValue)
		End


		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@intJobRunLogID As VarChar)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Claim - Set highlight fields
		*************************************************************************/	
		Set  @varLogMsg = 'Claim - Set highlight fields'

		Update D
			Set	Field15 = Case When Field50 Like '%Field15%' Then '<H>' Else '' End  + IsNull(Field15,''),
				Field16 = Case When Field50 Like '%Field16%' Then '<H>' Else '' End  + IsNull(Field16,''),
				Field18 = Case When Field50 Like '%Field18%' Then '<H>' Else '' End  + IsNull(Field18,''),
				Field19 = Case When Field50 Like '%Field19%' Then '<H>' Else '' End  + IsNull(Field19,''),
				Field27 = Case When Field50 Like '%Field27%' Then '<H>' Else '' End  + IsNull(Field27,''),
				Field28 = Case When Field50 Like '%Field28%' Then '<H>' Else '' End  + IsNull(Field28,''),
				Field29 = Case When Field50 Like '%Field29%' Then '<H>' Else '' End  + IsNull(Field29,''),
				Field30 = Case When Field50 Like '%Field30%' Then '<H>' Else '' End  + IsNull(Field30,''),
				Field31 = Case When Field50 Like '%Field31%' Then '<H>' Else '' End  + IsNull(Field31,''),
				Field32 = Case When Field50 Like '%Field32%' Then '<H>' Else '' End  + IsNull(Field32,''),
				Field33 = Case When Field50 Like '%Field33%' Then '<H>' Else '' End  + IsNull(Field33,''),
				Field34 = Case When Field50 Like '%Field34%' Then '<H>' Else '' End  + IsNull(Field34,''),
				Field35 = Case When Field50 Like '%Field35%' Then '<H>' Else '' End  + IsNull(Field35,''),
				Field36 = Case When Field50 Like '%Field36%' Then '<H>' Else '' End  + IsNull(Field36,''),
				Field37 = Case When Field50 Like '%Field37%' Then '<H>' Else '' End  + IsNull(Field37,'')
		From DataIOGenericFMLA D
		Where mapJobID = @intJobID
			And mapRecordType = 'CLM'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		FMLA - Set highlight fields
		*************************************************************************/	
		Set  @varLogMsg = 'FMLA - Set highlight fields'

		Update D
			Set	Field13 = Case When Field50 Like '%Field13%' Then '<H>' Else '' End  + IsNull(Field13,''),
				Field14 = Case When Field50 Like '%Field14%' Then '<H>' Else '' End  + IsNull(Field14,''),
				Field15 = Case When Field50 Like '%Field15%' Then '<H>' Else '' End  + IsNull(Field15,'')
		From DataIOGenericFMLA D
		Where mapJobID = @intJobID
			And mapRecordType = 'EV'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


	End Try

	Begin Catch
	   --Get the SP Name from the SysObjects Table
		Set @varStoredProc = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   SELECT @varLogMsg = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   SET @varLogMsg = @varStoredProc + ' :: ' + ISNULL(@varLogMsg,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varLogMsg, 0 ,0

	   RAISERROR(@varLogMsg, 16, 1)
	End Catch
End
Go

Exec  DBA.STAGETODBO
Go