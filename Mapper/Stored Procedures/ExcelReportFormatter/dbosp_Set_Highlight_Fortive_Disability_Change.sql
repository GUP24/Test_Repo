Create Procedure stage.sp_Set_Highlight_Fortive_Disability_Change (@intClientID Int, @intJobID Int)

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
									
		If @vcRegValue Is Null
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
		Set highlight fields - New FMLA
		*************************************************************************/	
		Set  @varLogMsg = 'Set highlight fields - New FMLA'

		Update D
			Set	Field1 = '<H><B>' + IsNull(Field1,''),
				Field2 = '<H><B>' + IsNull(Field2,''),
				Field3 = '<H><B>' + IsNull(Field3,''),
				Field4 = '<H><B>' + IsNull(Field4,''),
				Field5 = '<H><B>' + IsNull(Field5,''),
				Field6 = '<H><B>' + IsNull(Field6,''),
				Field7 = '<H><B>' + IsNull(Field7,''),
				Field8 = '<H><B>' + IsNull(Field8,''),
				Field9 = '<H><B>' + IsNull(Field9,''),
				Field10 = '<H><B>' + IsNull(Field10,''),
				Field11 = '<H><B>' + IsNull(Field11,''),
				Field12 = '<H><B>' + IsNull(Field12,''),
				Field13 = '<H><B>' + IsNull(Field13,''),
				Field14 = '<H><B>' + IsNull(Field14,''),
				Field15 = '<H><B>' + IsNull(Field15,''),
				Field16 = '<H><B>' + IsNull(Field16,''),
				Field17 = '<H><B>' + IsNull(Field17,''),
				Field18 = '<H><B>' + IsNull(Field18,''),
				Field19 = '<H><B>' + IsNull(Field19,''),
				Field20 = '<H><B>' + IsNull(Field20,''),
				Field21 = '<H><B>' + IsNull(Field21,''),
				Field22 = '<H><B>' + IsNull(Field22,''),
				Field23 = '<H><B>' + IsNull(Field23,'')
		From DataIOGenericFMLA_230 D
		Where mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And Field1 = 'N'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set highlight fields - New STD
		*************************************************************************/	
		Set  @varLogMsg = 'Set highlight fields - New STD'

		Update D
			Set	Field1 = '<H><B>' + IsNull(Field1,''),
				Field2 = '<H><B>' + IsNull(Field2,''),
				Field3 = '<H><B>' + IsNull(Field3,''),
				Field4 = '<H><B>' + IsNull(Field4,''),
				Field5 = '<H><B>' + IsNull(Field5,''),
				Field6 = '<H><B>' + IsNull(Field6,''),
				Field7 = '<H><B>' + IsNull(Field7,''),
				Field8 = '<H><B>' + IsNull(Field8,''),
				Field9 = '<H><B>' + IsNull(Field9,''),
				Field10 = '<H><B>' + IsNull(Field10,''),
				Field11 = '<H><B>' + IsNull(Field11,''),
				Field12 = '<H><B>' + IsNull(Field12,''),
				Field13 = '<H><B>' + IsNull(Field13,''),
				Field14 = '<H><B>' + IsNull(Field14,''),
				Field15 = '<H><B>' + IsNull(Field15,''),
				Field16 = '<H><B>' + IsNull(Field16,''),
				Field17 = '<H><B>' + IsNull(Field17,''),
				Field18 = '<H><B>' + IsNull(Field18,''),
				Field19 = '<H><B>' + IsNull(Field19,''),
				Field20 = '<H><B>' + IsNull(Field20,''),
				Field21 = '<H><B>' + IsNull(Field21,''),
				Field22 = '<H><B>' + IsNull(Field22,''),
				Field23 = '<H><B>' + IsNull(Field23,''),
				Field24 = '<H><B>' + IsNull(Field24,''),
				Field25 = '<H><B>' + IsNull(Field25,''),
				Field26 = '<H><B>' + IsNull(Field26,''),
				Field27 = '<H><B>' + IsNull(Field27,''),
				Field28 = '<H><B>' + IsNull(Field28,''),
				Field29 = '<H><B>' + IsNull(Field29,''),
				Field30 = '<H><B>' + IsNull(Field30,''),
				Field31 = '<H><B>' + IsNull(Field31,'')
		From DataIOGenericFMLA_230 D
		Where mapJobID = @intJobID
			And mapRecordType = 'DT-STD'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And Field1 = 'N'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set highlight fields - New INT
		*************************************************************************/	
		Set  @varLogMsg = 'Set highlight fields - New INT'

		Update D
			Set	Field1 = '<H><B>' + IsNull(Field1,''),
				Field2 = '<H><B>' + IsNull(Field2,''),
				Field3 = '<H><B>' + IsNull(Field3,''),
				Field4 = '<H><B>' + IsNull(Field4,''),
				Field5 = '<H><B>' + IsNull(Field5,''),
				Field6 = '<H><B>' + IsNull(Field6,''),
				Field7 = '<H><B>' + IsNull(Field7,''),
				Field8 = '<H><B>' + IsNull(Field8,''),
				Field9 = '<H><B>' + IsNull(Field9,''),
				Field10 = '<H><B>' + IsNull(Field10,''),
				Field11 = '<H><B>' + IsNull(Field11,''),
				Field12 = '<H><B>' + IsNull(Field12,''),
				Field13 = '<H><B>' + IsNull(Field13,''),
				Field14 = '<H><B>' + IsNull(Field14,''),
				Field15 = '<H><B>' + IsNull(Field15,''),
				Field16 = '<H><B>' + IsNull(Field16,'')
		From DataIOGenericFMLA_230 D
		Where mapJobID = @intJobID
			And mapRecordType = 'DT-INT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And Field1 = 'N'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		Set highlight fields - Changes FMLA
		*************************************************************************/	
		Set  @varLogMsg = 'Set highlight fields - Changes'

		Update D
			Set	Field1 = '<H><B>' + IsNull(Field1,''),
				Field2 = Case When Field40 Like '%Field02%' Then '<H><B>' Else '' End  + IsNull(Field2,''),
				Field3 = Case When Field40 Like '%Field03%' Then '<H><B>' Else '' End  + IsNull(Field3,''),
				Field4 = Case When Field40 Like '%Field04%' Then '<H><B>' Else '' End  + IsNull(Field4,''),
				Field5 = Case When Field40 Like '%Field05%' Then '<H><B>' Else '' End  + IsNull(Field5,''),
				Field6 = Case When Field40 Like '%Field06%' Then '<H><B>' Else '' End  + IsNull(Field6,''),
				Field7 = Case When Field40 Like '%Field07%' Then '<H><B>' Else '' End  + IsNull(Field7,''),
				Field8 = Case When Field40 Like '%Field08%' Then '<H><B>' Else '' End  + IsNull(Field8,''),
				Field9 = Case When Field40 Like '%Field09%' Then '<H><B>' Else '' End  + IsNull(Field9,''),
				Field10 = Case When Field40 Like '%Field10%' Then '<H><B>' Else '' End  + IsNull(Field10,''),
				Field11 = Case When Field40 Like '%Field11%' Then '<H><B>' Else '' End  + IsNull(Field11,''),
				Field12 = Case When Field40 Like '%Field12%' Then '<H><B>' Else '' End  + IsNull(Field12,''),
				Field13 = Case When Field40 Like '%Field13%' Then '<H><B>' Else '' End  + IsNull(Field13,''),
				Field14 = Case When Field40 Like '%Field14%' Then '<H><B>' Else '' End  + IsNull(Field14,''),
				Field15 = Case When Field40 Like '%Field15%' Then '<H><B>' Else '' End  + IsNull(Field15,''),
				Field16 = Case When Field40 Like '%Field16%' Then '<H><B>' Else '' End  + IsNull(Field16,''),
				Field17 = Case When Field40 Like '%Field17%' Then '<H><B>' Else '' End  + IsNull(Field17,''),
				Field18 = Case When Field40 Like '%Field18%' Then '<H><B>' Else '' End  + IsNull(Field18,''),
				Field19 = Case When Field40 Like '%Field19%' Then '<H><B>' Else '' End  + IsNull(Field19,''),
				Field20 = Case When Field40 Like '%Field20%' Then '<H><B>' Else '' End  + IsNull(Field20,''),
				Field21 = Case When Field40 Like '%Field21%' Then '<H><B>' Else '' End  + IsNull(Field21,''),
				Field22 = Case When Field40 Like '%Field22%' Then '<H><B>' Else '' End  + IsNull(Field22,''),
				Field23 = Case When Field40 Like '%Field23%' Then '<H><B>' Else '' End  + IsNull(Field23,'')
		From DataIOGenericFMLA_230 D
		Where mapJobID = @intJobID
			And mapRecordType = 'DT'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And mapActionCode = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set highlight fields - Changes STD
		*************************************************************************/	
		Set  @varLogMsg = 'Set highlight fields - Changes STD'

		Update D
			Set	Field1 = '<H><B>' + IsNull(Field1,''),
				Field2 = Case When Field40 Like '%Field02%' Then '<H><B>' Else '' End  + IsNull(Field2,''),
				Field3 = Case When Field40 Like '%Field03%' Then '<H><B>' Else '' End  + IsNull(Field3,''),
				Field4 = Case When Field40 Like '%Field04%' Then '<H><B>' Else '' End  + IsNull(Field4,''),
				Field5 = Case When Field40 Like '%Field05%' Then '<H><B>' Else '' End  + IsNull(Field5,''),
				Field6 = Case When Field40 Like '%Field06%' Then '<H><B>' Else '' End  + IsNull(Field6,''),
				Field7 = Case When Field40 Like '%Field07%' Then '<H><B>' Else '' End  + IsNull(Field7,''),
				Field8 = Case When Field40 Like '%Field08%' Then '<H><B>' Else '' End  + IsNull(Field8,''),
				Field9 = Case When Field40 Like '%Field09%' Then '<H><B>' Else '' End  + IsNull(Field9,''),
				Field10 = Case When Field40 Like '%Field10%' Then '<H><B>' Else '' End  + IsNull(Field10,''),
				Field11 = Case When Field40 Like '%Field11%' Then '<H><B>' Else '' End  + IsNull(Field11,''),
				Field12 = Case When Field40 Like '%Field12%' Then '<H><B>' Else '' End  + IsNull(Field12,''),
				Field13 = Case When Field40 Like '%Field13%' Then '<H><B>' Else '' End  + IsNull(Field13,''),
				Field14 = Case When Field40 Like '%Field14%' Then '<H><B>' Else '' End  + IsNull(Field14,''),
				Field15 = Case When Field40 Like '%Field15%' Then '<H><B>' Else '' End  + IsNull(Field15,''),
				Field16 = Case When Field40 Like '%Field16%' Then '<H><B>' Else '' End  + IsNull(Field16,''),
				Field17 = Case When Field40 Like '%Field17%' Then '<H><B>' Else '' End  + IsNull(Field17,''),
				Field18 = Case When Field40 Like '%Field18%' Then '<H><B>' Else '' End  + IsNull(Field18,''),
				Field19 = Case When Field40 Like '%Field19%' Then '<H><B>' Else '' End  + IsNull(Field19,''),
				Field20 = Case When Field40 Like '%Field20%' Then '<H><B>' Else '' End  + IsNull(Field20,''),
				Field21 = Case When Field40 Like '%Field21%' Then '<H><B>' Else '' End  + IsNull(Field21,''),
				Field22 = Case When Field40 Like '%Field22%' Then '<H><B>' Else '' End  + IsNull(Field22,''),
				Field23 = Case When Field40 Like '%Field23%' Then '<H><B>' Else '' End  + IsNull(Field23,''),
				Field24 = Case When Field40 Like '%Field24%' Then '<H><B>' Else '' End  + IsNull(Field24,''),
				Field25 = Case When Field40 Like '%Field25%' Then '<H><B>' Else '' End  + IsNull(Field25,''),
				Field26 = Case When Field40 Like '%Field26%' Then '<H><B>' Else '' End  + IsNull(Field26,''),
				Field27 = Case When Field40 Like '%Field27%' Then '<H><B>' Else '' End  + IsNull(Field27,''),
				Field28 = Case When Field40 Like '%Field28%' Then '<H><B>' Else '' End  + IsNull(Field28,''),
				Field29 = Case When Field40 Like '%Field29%' Then '<H><B>' Else '' End  + IsNull(Field29,''),
				Field30 = Case When Field40 Like '%Field30%' Then '<H><B>' Else '' End  + IsNull(Field30,''),
				Field31 = Case When Field40 Like '%Field31%' Then '<H><B>' Else '' End  + IsNull(Field31,'')
		From DataIOGenericFMLA_230 D
		Where mapJobID = @intJobID
			And mapRecordType = 'DT-STD'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And mapActionCode = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set highlight fields - Changes INT
		*************************************************************************/	
		Set  @varLogMsg = 'Set highlight fields - Changes INT'

		Update D
			Set	Field1 = '<H><B>' + IsNull(Field1,''),
				Field2 = Case When Field40 Like '%Field02%' Then '<H><B>' Else '' End  + IsNull(Field2,''),
				Field3 = Case When Field40 Like '%Field03%' Then '<H><B>' Else '' End  + IsNull(Field3,''),
				Field4 = Case When Field40 Like '%Field04%' Then '<H><B>' Else '' End  + IsNull(Field4,''),
				Field5 = Case When Field40 Like '%Field05%' Then '<H><B>' Else '' End  + IsNull(Field5,''),
				Field6 = Case When Field40 Like '%Field06%' Then '<H><B>' Else '' End  + IsNull(Field6,''),
				Field7 = Case When Field40 Like '%Field07%' Then '<H><B>' Else '' End  + IsNull(Field7,''),
				Field8 = Case When Field40 Like '%Field08%' Then '<H><B>' Else '' End  + IsNull(Field8,''),
				Field9 = Case When Field40 Like '%Field09%' Then '<H><B>' Else '' End  + IsNull(Field9,''),
				Field10 = Case When Field40 Like '%Field10%' Then '<H><B>' Else '' End  + IsNull(Field10,''),
				Field11 = Case When Field40 Like '%Field11%' Then '<H><B>' Else '' End  + IsNull(Field11,''),
				Field12 = Case When Field40 Like '%Field12%' Then '<H><B>' Else '' End  + IsNull(Field12,''),
				Field13 = Case When Field40 Like '%Field13%' Then '<H><B>' Else '' End  + IsNull(Field13,''),
				Field14 = Case When Field40 Like '%Field14%' Then '<H><B>' Else '' End  + IsNull(Field14,''),
				Field15 = Case When Field40 Like '%Field15%' Then '<H><B>' Else '' End  + IsNull(Field15,''),
				Field16 = Case When Field40 Like '%Field16%' Then '<H><B>' Else '' End  + IsNull(Field16,'')
		From DataIOGenericFMLA_230 D
		Where mapJobID = @intJobID
			And mapRecordType = 'DT-int'
			And mapDirectionFlag = 0
			And mapErrorCode Is Null
			And mapActionCode = 'C'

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