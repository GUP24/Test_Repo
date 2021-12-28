Create Procedure Stage.sp_CustomTrackChange_Costco_KP_FML (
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

Authors : Ray Shannon	29th January 2018 

History	:

Notes	:

*******************************************************************/

	Declare @varStoredProc	varchar(200)
	Declare @varLogMsg		varchar(500)
	Declare @vcRegValue		varchar(255)
	Declare @varSPName		varchar(200)
	Declare @varMessage		varchar(200)
	Declare @varCount		Int
	Declare @RunDate DateTime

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
		Set Run Date
		*******************************************************************/
		Set @varLogMsg = 'Set Run Date'

		Exec sp_mapGetDBRegValue @intClientID,
			@intJobID,
			'JobRunDate',
			@vcRegValue OUTPUT

		If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)
		Begin
			Set @RunDate = GetDate()
		End
		Else
		Begin
			Set @RunDate = Convert (DateTime, @vcRegValue)
		End

		Set @varLogMsg = @varLogMsg + ' - ' + Convert (Varchar,@RunDate,106) 
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Update the Deleted Reason if Deleted On Field is not Null
		*************************************************************************/	
		Set  @varLogMsg = 'Update the Deleted Reason'

		Update D
			Set	Field21 = 'Cancelled'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType In ('D','AU')
			And D.mapDirectionFlag = 0
			And ISNULL(D.Field20,'') != ''

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Set Leave to Closed if no Open Periods
		*************************************************************************/	
		Set  @varLogMsg = 'Set Leave to Closed if no Open Periods'

		Select Distinct
			D.KeyField1,
			D.Field14,
			D.mapRecordType
		Into #TmpPeriodClosed
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType In ('D','AU')
			And D.mapDirectionFlag = 0
			And D.Field14 = 'Open'

		Update D
			Set	mapErrorCode = '99'
		From DataIOGenericFMLA D
		Left Join #TmpPeriodClosed C
			On	C.KeyField1 = D.KeyField1
			And C.mapRecordType = D.mapRecordType
		Where	D.mapJobID = @intJobID
			And D.mapRecordType In ('D','AU')
			And D.mapDirectionFlag = 0
			And C.KeyField1 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Strore Closed Date on Detail Records
		*************************************************************************/	
		Set  @varLogMsg = 'Store Closed Date on Detail Records'

		Select
			KeyField1,
			mapRecordType,
			Min (Field61) As Field61
		Into #TmpCloseDates
		From ArchiveDataIOGenericFMLA A
		Where	A.mapJobID = @intJobID
			And A.mapRecordType In ('D','AU')
			And A.mapDirectionFlag = 0
			And A.Field60 = 'C'
			And A.Field61 Is Not Null
		Group By
			KeyField1,
			mapRecordType

		Update D
			Set	Field61 = IsNull (A.Field61, Convert (VarChar, @RunDate,112))
		From DataIOGenericFMLA D
		Left Join #TmpCloseDates A
			On	A.KeyField1 = D.KeyField1
			And A.mapRecordType = D.mapRecordType
		Where	D.mapJobID = @intJobID
			And D.mapRecordType In ('D','AU')
			And D.mapDirectionFlag = 0
			And D.Field60 = 'C'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Update RTW Date
		*************************************************************************/	
		Set  @varLogMsg = 'Update RTW Date'

		Select *
		Into #TmpDataIOGenericFMLA
		From DataIOGenericFMLA
		Where	mapJobID = @intJobID
			And mapRecordType In ('D','AU')
			And mapDirectionFlag = 0
			And mapErrorCode Is Null

		Update D
			Set	Field25 = Convert(VarChar(10),Cast (D.Field42 As DateTime),101)
		From DataIOGenericFMLA D
		Where D.mapJobID = @intJobID
			And D.mapRecordType In ('D','AU')
			And D.mapDirectionFlag = 0
			And D.Field42 Is Not Null
			And Cast (D.Field42 As DateTime)  > Cast (D.Field40 As DateTime)
			And D.KeyField3 = (Select Top 1 Lv2.KeyField3
								From #TmpDataIOGenericFMLA Lv2
								Where Lv2.mapJobID = @intJobID
									And Lv2.mapRecordType = D.mapRecordType
									And Lv2.mapDirectionFlag = 0
									And Lv2.mapErrorCode Is Null
									And Lv2.Field42 Is Not Null
									And Lv2.KeyField1 = D.KeyField1
									And Cast (Lv2.Field40 As DateTime) <= Cast (Lv2.Field42 As DateTime)
								Order By Cast (Lv2.Field40 As DateTime) Desc)

		Drop Table #TmpDataIOGenericFMLA

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Restore period RTW Date when RTW date has changed
		*************************************************************************/	
		Set  @varLogMsg = 'Restore period RTW Date when RTW date has changed'

		Update D
			Set	Field25 = A.Field25
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.mapRecordType = 'D'
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = D.KeyField2
			And A.KeyField3 = D.KeyField3
			And A.Field25 Is Not Null
		Where	D.mapJobID = @intJobID
			And D.mapRecordType In ('D','AU')
			And D.mapDirectionFlag = 0
			And D.Field25 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Detail Records prior to Period Start Date
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Detail Records prior to Period Start Date'

		Update D
			Set	mapErrorCode = '99'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType In ('D','AU')
			And D.mapDirectionFlag = 0
			And CAST(D.Field61 as Date) < DATEADD(year,-2,@RunDate)

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Error out Detail Records with no Open Employee Records
		*************************************************************************/	
		Set  @varLogMsg = 'Error out Detail Records with no Open Employee Records'

		Select Distinct
			D.Field6,
			D.mapRecordType
		Into #TmpClosed
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And A.mapRecordType = 'D'
			And A.KeyField1 = D.KeyField1
			And A.KeyField2 = D.KeyField2
			And A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType In ('D','AU')
			And D.mapDirectionFlag = 0
			And (	D.Field60 = 'O'
				 or D.Field14 = 'Open'
				 or A.Field61 Is Null)

		Update D
			Set	mapErrorCode = '99'
		From DataIOGenericFMLA D
		Left Join #TmpClosed C
			On	C.Field6 = D.Field6
			And C.mapRecordType = D.mapRecordType
		Where	D.mapJobID = @intJobID
			And D.mapRecordType In ('D','AU')
			And D.mapDirectionFlag = 0
			And C.Field6 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
		
/*
		/*************************************************************************
		If the claim is still open then the claim should say Leave for all leave periods that are within  the leave
		*************************************************************************/	
		Set  @varLogMsg = 'If the claim is still open then the claim should say Leave for all leave periods that are within  the leave'

		Update D
			Set Field11 = D2.Field11
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA D2
			On	D2.mapJobID = @intJobID
			And D2.mapRecordType = 'D'
			And D2.mapDirectionFlag = 0
			And D2.mapErrorCode Is Null
			And D2.Keyfield1 = D.Keyfield1
			And D2.Keyfield2 = D.Keyfield2
			And D2.Field11 = 'Leave'
		Where D.mapJobID = @intJobID
			And D.mapRecordType = 'D'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field11 <> 'Leave'
	
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
*/		
		/*************************************************************************
		*************************************************************************/	
	End Try

	Begin Catch
	   --Get the SP Name from OBJECT_NAME(@@PROCID)
	   Select @varSPName = OBJECT_NAME(@@PROCID)

	   -- Store the Error Message in the var
	   Select @varMessage = ERROR_MESSAGE()

	   --This will Raise the Error with the SP Name :: Error Message Set Above
	   Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

	   /*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
	   Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

	   RaisError (@varMessage, 16, 1)
	
	End Catch
End
Go

Exec dba.StageToDBO
Go