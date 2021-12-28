create procedure stage.sp_CustomTrackChange_Massachusetts_Waiver (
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

Authors : Sean Macklin	15-Sep-2014 QC# 195399

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
	Declare @varMessage		varchar(200)
	Declare @varCount		Int

	/*
	 DECLARE @intClientID		int
	 DECLARE @intJobID			int
	 DECLARE @intJobRunLogID	int
	 DECLARE @intTestMode		int
	 DECLARE @intAuditMode		int
	 DECLARE @intTrackChanges	int

	 SET  @intClientID		= 22064
	 SET  @intJobID			= 3606
	 SET  @intJobRunLogID	= -1
	 SET  @intTestMode		= 0
	 SET  @intAuditMode		= 0
	 SET  @intTrackChanges	= 1
	*/

	Set @varStoredProc = 'sp_CustomTrackChange_Massachusetts_Waiver'

	Begin Try
		/*************************************************************************
		Error out records that opened and closed in same motnh
		*************************************************************************/	
		Set  @varLogMsg = 'Error out records that opened and closed in same motnh'
		
		Update D
			Set mapErrorCode = 99
		From DataIOGenericBAS D
		Inner Join ArchiveDataIOGenericBAS A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field8 = 'CLOSED'
			And A.Field8 = 'CLOSED'
			And A.Field6 Is Not Null
			
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Update Changed Closed Future Records to Last sent Status
		*************************************************************************/	
		Set  @varLogMsg = 'Update Changed Closed Future Records to Last sent Status'
		
		Update D
			Set Field8 = A.Field8,
				Field9 = A.Field9,
				mapActionCode = Case When	D.Field2 = A.Field2
										And D.Field3 = A.Field3
										And D.Field5 = A.Field5 Then Null
									Else 'C'
								End
		From DataIOGenericBAS D
		Inner Join ArchiveDataIOGenericBAS A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field8 = 'CLOSED'
			And D.Field6 Is Null
		
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Error out New Closed Future Records to Last sent Status
		*************************************************************************/	
		Set  @varLogMsg = 'Error out New Closed Future Records to Last sent Status'
		
		Update D
			Set mapErrorCode = 98
		From DataIOGenericBAS D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'N'
			And D.Field8 = 'CLOSED'
			And D.Field6 Is Null
			
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Update flag for Changed First Payment Date
		*************************************************************************/	
		Set  @varLogMsg = 'Update flag for Changed First Payment Date'

		Update D
			Set D.mapActionCode = 'C'
		From DataIOGenericBAS D
		Left Join ArchiveDataIOGenericBAS A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode Is Null
			And IsNull (D.Field4,'') <> IsNull (A.Field4,D.Field4)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Set Change Indicator
		*************************************************************************/	
		Set  @varLogMsg = 'Set Change Indicator'

		Update D
			Set Field10 = D.mapActionCode
		From DataIOGenericBAS D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Set Re-open / Recurrent Date
		*************************************************************************/	
		Set  @varLogMsg = 'Set Re-open / Recurrent Date'
		
		Update D
			Set Field7 = IsNull (D.Field11, D.Field5)
		From DataIOGenericBAS D
		Inner Join ArchiveDataIOGenericBAS A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.Field8 = 'OPEN'
			And A.Field8 = 'CLOSED'
			
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		/*************************************************************************
		Mark Highlight Fields
		*************************************************************************/	
		Set  @varLogMsg = 'Mark Highlight Fields'

		Update D
			Set Field12 = Case When IsNull (D.Field5,'') <> IsNull (A.Field5,'') or D.mapActionCode = 'N' And D.Field5 Is Not Null Then 'Field05' Else '' End
						+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') or D.mapActionCode = 'N' And D.Field6 Is Not Null Then 'Field06' Else '' End
/*
			Set Field12 = Case When IsNull (D.Field1,'') <> IsNull (A.Field1,'') or D.mapActionCode = 'N' Then 'Field01' Else '' End
						+ Case When IsNull (D.Field2,'') <> IsNull (A.Field2,'') or D.mapActionCode = 'N' Then 'Field02' Else '' End
						+ Case When IsNull (D.Field3,'') <> IsNull (A.Field3,'') or D.mapActionCode = 'N' Then 'Field03' Else '' End
						+ Case When IsNull (D.Field4,'') <> IsNull (A.Field4,'') or D.mapActionCode = 'N' Then 'Field04' Else '' End
						+ Case When IsNull (D.Field5,'') <> IsNull (A.Field5,'') or D.mapActionCode = 'N' Then 'Field05' Else '' End
						+ Case When IsNull (D.Field6,'') <> IsNull (A.Field6,'') or D.mapActionCode = 'N' Then 'Field06' Else '' End
						+ Case When IsNull (D.Field7,'') <> IsNull (A.Field7,'') or D.mapActionCode = 'N' Then 'Field07' Else '' End
						+ Case When IsNull (D.Field8,'') <> IsNull (A.Field8,'') or D.mapActionCode = 'N' Then 'Field08' Else '' End
						+ Case When IsNull (D.Field9,'') <> IsNull (A.Field9,'') or D.mapActionCode = 'N' Then 'Field09' Else '' End
						+ Case When D.mapActionCode = 'N' Then 'Field10' Else '' End 
*/
		From DataIOGenericBAS D
		Left Join ArchiveDataIOGenericBAS A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField2 = D.KeyField2
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'DT'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode Is Not Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try
	
	Begin Catch
	   --Get the SP Name
	   SELECT @varSPName = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   SELECT @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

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
