Create Procedure stage.sp_CustomTrackChange_Ally_Status_FileV2 (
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

Authors : Sean Macklin	14 July 2014 QC# 193910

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
			Set @runDate = GetDate()
		End
		Else
		Begin
			Set @runDate = Convert (DateTime, @vcRegValue)
		End

		Set @sRunDate = Convert (VarChar(8),@RunDate,112) 
		Set @vcRegValue = NULL

		Set @varLogMsg = @varLogMsg + ' - ' + @sRunDate
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		SISTD - Set Closed claims to Open if they have never reported as Open
		*************************************************************************/	
		Set  @varLogMsg = 'SISTD - Set Closed claims to Open if they have never reported as Open'

		Update D
			Set KeyField3 = 'OP',
				Field23 = 'Open',
				Field43 = Case when D.Field43 = 'TERM' Then 'PAYINP' Else D.Field43 End,
				Field69 = 'Set Closed claims to Open if they have never reported as Open'
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField3 = 'OP'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'CLM'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And IsNull (D.mapActionCode,'') = 'N'
			And D.KeyField3 = 'CL'
			And A.KeyField1 Is Null
			And D.Field43 <> 'MUERR'
			
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		SISTD - Error out reported Closed Claims
		*************************************************************************/	
		Set  @varLogMsg = 'SISTD - Error out reported Closed Claims'

		Update D
			Set mapErrorCode = 98,
				Field69 = 'SISTD - Error out reported Closed Claims'
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'CLM'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.KeyField3 = 'CL'
			And D.Field63 Is Null
			
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		FMLA - Error out reported Closed Events
		*************************************************************************/	
		Set  @varLogMsg = 'FMLA - Error out reported Closed Events'

		Update D
			Set mapErrorCode = 98,
				Field69 = 'FMLA - Error out reported Closed Events'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'EV'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And IsNull (D.mapActionCode,'') <> 'N'
			And KeyField3 = 'CL'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		FMLA - Error out Closed Mat Leaves with a following Bonding Leave
		*************************************************************************/	
		Set  @varLogMsg = 'FMLA - Error out Closed Mat Leaves with a following Bonding Leave'

		Update D
			Set mapErrorCode = 98,
				Field69 = 'FMLA - Error out Closed Mat Leaves with a following Bonding Leave'
		From DataIOGenericFMLA D
		Inner Join DataIOGenericFMLA DBon
			On DBon.mapJobId = D.mapJobId
			And DBon.KeyField1 = D.Field40
			And DBon.mapRecordType = 'EV'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'EV'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field12 = 'Closed'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		LTD - Error out reported Termed Employees
		*************************************************************************/	
		Set  @varLogMsg = 'LTD - Error out reported Termed Employees'

		Update D
			Set mapErrorCode = 97,
				Field69 = 'LTD - Error out reported Termed Employees'
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField3 = D.KeyField3
			And A.Field42 Is Not Null
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'CLM'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field42 Is Not Null
			And D.Field39 = 'LTD'
						
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		FMLA - Error out reported Termed Employees
		*************************************************************************/	
		Set  @varLogMsg = 'FMLA - Error out reported Termed Employees'

		Update D
			Set mapErrorCode = 97,
				Field32 = A.Field32,
				Field69 = 'FMLA - Error out reported Termed Employees'
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
--			And	A.KeyField3 = D.KeyField3
			And A.Field32 Is Not Null
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'EV'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
						
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		SISTD - Mark Highlight Fields
		*************************************************************************/	
		Set  @varLogMsg = 'SISTD - Mark Highlight Fields'

		Update D
			Set Field50 = Case When IsNull (D.Field15,'') <> IsNull (A.Field15,'') Then 'Field15' Else '' End
						+ Case When IsNull (D.Field16,'') <> IsNull (A.Field16,'') Then 'Field16' Else '' End
						+ Case When IsNull (D.Field18,'') <> IsNull (A.Field18,'') Then 'Field18' Else '' End
						+ Case When IsNull (D.Field19,'') <> IsNull (A.Field19,'') Then 'Field19' Else '' End
						+ Case When IsNull (D.Field27,'') <> IsNull (A.Field27,'') Then 'Field27' Else '' End
						+ Case When IsNull (D.Field28,'') <> IsNull (A.Field28,'') Then 'Field28' Else '' End
						+ Case When IsNull (D.Field29,'') <> IsNull (A.Field29,'') Then 'Field29' Else '' End
						+ Case When IsNull (D.Field30,'') <> IsNull (A.Field30,'') Then 'Field30' Else '' End
						+ Case When IsNull (D.Field31,'') <> IsNull (A.Field31,'') Then 'Field31' Else '' End
						+ Case When IsNull (D.Field32,'') <> IsNull (A.Field32,'') Then 'Field32' Else '' End
						+ Case When IsNull (D.Field33,'') <> IsNull (A.Field33,'') Then 'Field33' Else '' End
						+ Case When IsNull (D.Field34,'') <> IsNull (A.Field34,'') Then 'Field34' Else '' End
						+ Case When IsNull (D.Field35,'') <> IsNull (A.Field35,'') Then 'Field35' Else '' End
						+ Case When IsNull (D.Field36,'') <> IsNull (A.Field36,'') Then 'Field36' Else '' End
						+ Case When IsNull (D.Field37,'') <> IsNull (A.Field37,'') Then 'Field37' Else '' End
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField3 = D.KeyField3
			And A.mapErrorCode Is Null
			And IsNull (A.mapActionCode,'') != 'T'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'CLM'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode In ('N','C')
			And (   (IsNull (D.Field15,'') <> IsNull (A.Field15,''))
				 or (IsNull (D.Field16,'') <> IsNull (A.Field16,''))
				 or (IsNull (D.Field18,'') <> IsNull (A.Field18,''))
				 or (IsNull (D.Field19,'') <> IsNull (A.Field19,''))
--				 or (IsNull (D.Field26,'') <> IsNull (A.Field26,''))
				 or (IsNull (D.Field27,'') <> IsNull (A.Field27,''))
				 or (IsNull (D.Field28,'') <> IsNull (A.Field28,''))
				 or (IsNull (D.Field29,'') <> IsNull (A.Field29,''))
				 or (IsNull (D.Field30,'') <> IsNull (A.Field30,''))
				 or (IsNull (D.Field31,'') <> IsNull (A.Field31,''))
				 or (IsNull (D.Field32,'') <> IsNull (A.Field32,''))
				 or (IsNull (D.Field33,'') <> IsNull (A.Field33,''))
				 or (IsNull (D.Field34,'') <> IsNull (A.Field34,''))
				 or (IsNull (D.Field35,'') <> IsNull (A.Field35,''))
				 or (IsNull (D.Field36,'') <> IsNull (A.Field36,''))
				 or (IsNull (D.Field37,'') <> IsNull (A.Field37,'')))

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		Claim - Set Payroll Action Needed field
		*************************************************************************/	
		Set  @varLogMsg = 'Claim - Set Payroll Action Needed field'

		Update D
			Set Field39 = Case 
							When D.KeyField3 = 'CL' Then 'Closed'
							When Not Exists (Select * From ArchiveDataIOGenericFMLA A2 Where A2.mapJobId = D.mapJobId And A2.mapRecordType = D.mapRecordType And A2.KeyField1 = D.KeyField1) Then 'New'
							When A.Field39 = 'Future' Then 'New'
--							When D.mapActionCode 'C' Then 'Changes'
--							When D.mapActionCode In ('N','C') Then 'Changes'
							When D.mapActionCode In ('N','C') And D.Field50 Is Not Null Then 'Changes'
							Else 'Ongoing'
						  End
		From DataIOGenericFMLA D
		Left Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField3 = D.KeyField3
			And IsNull (A.mapActionCode,'') <> 'T'
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'CLM'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.Field39 Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		FMLA - Mark Highlight Fields
		*************************************************************************/	
		Set  @varLogMsg = 'FMLA - Mark Highlight Fields'

		Update D
			Set Field50 = Case When IsNull (D.Field13,'') <> IsNull (A.Field13,'') Then 'Field13' Else '' End
						+ Case When IsNull (D.Field14,'') <> IsNull (A.Field14,'') Then 'Field14' Else '' End
						+ Case When IsNull (D.Field15,'') <> IsNull (A.Field15,'') Then 'Field15' Else '' End
		From DataIOGenericFMLA D
		Inner Join ArchiveDataIOGenericFMLA A
			On	A.mapJobId = D.mapJobId
			And	D.mapRecordType = A.mapRecordType
			And	A.KeyField1 = D.KeyField1
			And	A.KeyField3 = D.KeyField3
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'EV'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And D.mapActionCode = 'C'
			And D.KeyField3 = 'CL'
			And (   (IsNull (D.Field13,'') <> IsNull (A.Field13,''))
				 or (IsNull (D.Field14,'') <> IsNull (A.Field14,''))
				 or (IsNull (D.Field15,'') <> IsNull (A.Field15,'')))

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		FMLA - Set Payroll Action Needed field
		*************************************************************************/	
		Set  @varLogMsg = 'FMLA - Set Payroll Action Needed field'

		Update D
			Set Field29 = Case 
							When D.KeyField3 = 'CL' Then 'Closed'
							When D.mapActionCode = 'N' Then 'New'
							When D.mapActionCode = 'C' Then 'Changes'
							Else 'Ongoing'
						  End
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'EV'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		LTD - Error out reported records
		*************************************************************************/	
		Set  @varLogMsg = 'LTD - Error out reported records'

		Update D
			Set mapErrorCode = '99',
				Field69 = 'LTD - Error out reported records'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'LTD'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			And IsNull (mapActionCode,'') <> 'N'

		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


		/*************************************************************************
		FMLA - Error out reported Closed Claims
		*************************************************************************/	
		Set  @varLogMsg = 'FMLA - Error out reported Closed Claims'

		Update D
			Set mapErrorCode = 50,
				Field69 = 'SISTD - Error out reported Closed Claims'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'EV'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			and keyfield1 in (10254625,12000465,12113178)
			
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

		/*************************************************************************
		FMLA - Error out reported Closed Claims
		*************************************************************************/	
		Set  @varLogMsg = 'FMLA - Error out reported Closed Claims'

		Update D
			Set mapErrorCode = 50,
				Field69 = 'SISTD - Error out reported Closed Claims'
		From DataIOGenericFMLA D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType = 'EV'
			And D.mapDirectionFlag = 0
			And D.mapErrorCode Is Null
			and keyfield1 in (13157352,13223131,15021710,15064149,15342639,15390095,15542167)
			
		Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

	End Try

	Begin Catch
	   --Get the SP Name from the SysObjects Table
		Set @varStoredProc = OBJECT_NAME(@@PROCID)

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
Go

Exec  DBA.STAGETODBO
Go