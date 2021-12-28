Create Procedure stage.sp_TrackChanges_Tyson_ClaimStatus_232
	(
		@intClientID int,
		@intJobID int,
		@intJobRunLogID int,
		@intTestMode int,
		@intAuditMode int,
		@intTrackChanges int
	)

As Begin

/******************************************************************
Purpose : This Proc will perform post-track change logic for the
7/11 P01

Inputs : ClientID
JobID
LoadLogID
TestMode
AuditMode
Print SQL Only

Returns : None

Authors : Larry Huse 7/31/19

History: 

Notes:


*******************************************************************/

	Declare @intError int
	Declare @varMessage varchar(2000)
	Declare @varSPName varchar(100)
	Declare @varLogMsg varchar(255)
	Declare @vcRegValue varchar(255)
	declare @JobRunDate datetime

	Declare @intLastJobRunLogID int

	Set @varSPName = object_name(@@procid) 


	select @JobRunDate = convert(datetime,isnull(Value,Convert (VarChar(8),GetDate(),112)))
	from mapJobsRegistry
	where mapjobsid = @intJobID
	and KeyValue = 'JobRunDate'

	If (@intTrackChanges = 1)
	Begin

		/*************************************************************************
		Set ClosedJobRunDate for first time it shows on report.
		*************************************************************************/
		Set @varLogMsg = 'Set ClosedJobRunDate for first time it shows on report.'

		Update D
			Set Field50 = convert(varchar(10),@JobRunDate,112)
		From DataIOGeneric_232 D
		Where	D.mapJobID = @intJobID
			And d.mapRecordType in ( 'D','B')
			And d.mapErrorCode IS NULL
			And d.Field20 = 'CL'
			And d.mapActionCode in ('N','C')
			and not exists (select *
							from archivedataiogeneric_232 a
							where d.mapjobid = a.mapjobid
								and d.keyfield1 = a.keyfield1
								and d.keyfield2 = a.keyfield2
								and d.keyfield3 = a.keyfield3
								and d.maprecordtype = a.maprecordtype
								and a.Field20 = 'CL')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         


		If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

		/*************************************************************************
		Set ClosedJobRunDate to archive value when it is not a new record.
		*************************************************************************/
		Set @varLogMsg = 'Set ClosedJobRunDate to archive value when it is not a new record.'

		Update D
			Set Field50 = a.Field50
		From DataIOGeneric_232 D
			join archivedataiogeneric_232 a
				on d.mapjobid = a.mapjobid
					and d.keyfield1 = a.keyfield1
					and d.keyfield2 = a.keyfield2
					and d.keyfield3 = a.keyfield3
					and d.maprecordtype = a.maprecordtype
					and a.field20 = 'CL'
		Where	D.mapJobID = @intJobID
			And d.mapRecordType in ( 'D','B')
			And d.mapErrorCode IS NULL
			And d.Field20 = 'CL'
			And isnull(d.mapActionCode,'C') = 'C'

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         


		If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End



		/*************************************************************************
		Set mapErrorCode = 90 for closed records that are more than 2 weeks old.
		*************************************************************************/
		Set @varLogMsg = 'Set mapErrorCode = 90 for closed records that are more than 2 weeks old.'

		Update D
			set mapErrorCode = 90
		From DataIOGeneric_232 D
		Where	D.mapJobID = @intJobID
			And D.mapRecordType in ( 'D', 'B')
			And D.mapErrorCode IS NULL
			And D.Field20 = 'CL'
			And D.mapActionCode is null
			and datediff(d,convert(datetime,d.Field50),@JobRunDate) >= 14

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         

		If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End



		/*************************************************************************
		Set New or Change Identifier
		*************************************************************************/
		Set @varLogMsg = 'Set New or Change Identifier'

		Update D
			Set Field33 = mapActionCode
		From DataIOGeneric_232 D
		Where	D.mapJobID = @intJobID
			And mapRecordType in ('B','D')
			And mapActionCode In ('N','C')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         

		If @@ERROR != 0
		Begin
			Set @intError = 1
			Goto ERRORHANDLER
		End

		/******************************************************************                        
		 Detail Mapping - Detail Change                       
		*******************************************************************/                        
		Set @varLogMsg = 'Detail Mapping - Detail Change'                        
                
		Insert Into DataIOGeneric_232 (                        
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
		 KeyField3
		,Field1
		,Field2
		,Field3
		,Field4
		,Field5
		,Field6
		,Field7
		,Field8
		,Field9
		,Field10
		,Field11
		,Field12
		,Field13
		,Field14
		,Field15
		,Field16
		,Field17
		,Field18
		,Field19
		,Field20
		,Field21
		,Field22
		,Field23
		,Field24
		,Field25
		,Field26
		,Field27
		,Field28
		,Field29
		,Field30
		,Field31
		,Field32)     
      Select Distinct                      
		 @intJobID,              -- mapJobID                      
		 @intJobRunLogID,            -- mapJobRunLogID          
		 0,                -- mapDirectionFlag                      
		 d.mapSystemID,             -- mapSystemID                      
		 @intClientID,             -- mapClientID                                 
		 d.mapRecordType + 'C',               -- mapRecordType                                   
		 NULL,               -- mapActionCode  
		 null,				-- mapErrorCode                    
		 d.KeyField1,     -- KeyField1                  
		 d.KeyField2, -- KeyField2                  
		 d.KeyField3, -- KeyField3  
		 CASE WHEN ISNULL(D.Field1,'') = ISNULL(A.Field1,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field2,'') = ISNULL(A.Field2,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field3,'') = ISNULL(A.Field3,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field4,'') = ISNULL(A.Field4,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field5,'') = ISNULL(A.Field5,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field6,'') = ISNULL(A.Field6,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field7,'') = ISNULL(A.Field7,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field8,'') = ISNULL(A.Field8,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field9,'') = ISNULL(A.Field9,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field10,'') = ISNULL(A.Field10,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field11,'') = ISNULL(A.Field11,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field12,'') = ISNULL(A.Field12,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field13,'') = ISNULL(A.Field13,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field14,'') = ISNULL(A.Field14,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field15,'') = ISNULL(A.Field15,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field16,'') = ISNULL(A.Field16,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field17,'') = ISNULL(A.Field17,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field18,'') = ISNULL(A.Field18,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field19,'') = ISNULL(A.Field19,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field20,'') = ISNULL(A.Field20,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field21,'') = ISNULL(A.Field21,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field22,'') = ISNULL(A.Field22,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field23,'') = ISNULL(A.Field23,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field24,'') = ISNULL(A.Field24,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field25,'') = ISNULL(A.Field25,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field26,'') = ISNULL(A.Field26,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field27,'') = ISNULL(A.Field27,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field28,'') = ISNULL(A.Field28,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field29,'') = ISNULL(A.Field29,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field30,'') = ISNULL(A.Field30,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field31,'') = ISNULL(A.Field31,'')   THEN '' ELSE 'C' END,
		 CASE WHEN ISNULL(D.Field32,'') = ISNULL(A.Field32,'')   THEN '' ELSE 'C' END

	FROM DataIOGeneric_232 D
	INNER JOIN ArchiveDataIOGeneric_232 A
			ON D.mapJobID = A.mapJobID
			AND D.KeyField1 = A.KeyField1
			AND D.KeyField2 = A.KeyField2
			AND D.KeyField3 = A.KeyField3	
			and d.mapRecordType = a.mapRecordType
	WHERE D.mapJobID = @intJobID
		AND D.mapErrorCode IS NULL
		AND D.mapActionCode IS NOT NULL
		AND D.mapRecordType in ( 'D', 'B')

		Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                     
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                         


	End

	Return

	ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



		-- Store the Error Message in the var
		Select @varMessage =
		Case @intError
			When 1 Then 'Error: There was a problem with ' + @varLogMsg + '.'
			Else 'General Error at ' + Cast(@intError as varchar)
		End

		--This will Raise the Error with the SP Name :: Error Message Set Above
		Set @varMessage = @varSPName + ' :: ' + IsNull(@varMessage,'')

		/*************************************************************************
		Log Error and Conclude Job Logging to mapDataProcessorMonitor
		*************************************************************************/
		Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0


		RaisError(@varMessage, 16, 1)

		Return

End

go
dba.stagetodbo
go
