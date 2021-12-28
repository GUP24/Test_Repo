Create Procedure [dbo].[sp_TCS_JobLogic_Ally_Payroll_Controls_temp] (  
       @intClientID    as int,  
       @intJobID      as int,  
       @intSystemID  as int,  
       @intJobRunLogID  as int,  
       @intTestMode    as int,  
       @intAuditMode    as int,  
       @intTrackChanges as int)  
As Begin  
  
/******************************************************************  
Purpose : This Proc will run job-specific logic for the All Financial SI STD Payroll  
  
Inputs  :   ClientID  
   JobID  
   TestMode  
   AuditMode  
   TrackChanges  
  
Returns :   None  
  
Authors : Sean Macklin 09-08-2013  
  
History:  
  
Notes:  
  
*******************************************************************/  
Declare @intError  int  
Declare @varMessage  varchar(255)  
Declare @varSPName  varchar(50)  
  
Declare @varStoredProc varchar(200)  
Declare @varLogMsg  varchar(500)  
Declare @vcRegValue  varchar(255)  
Declare @dteRunDate  DateTime  
  
/*  
 Declare @intClientID  int  
 Declare @intJobID   int  
 Declare @intJobRunLogID  int  
 Declare @intTestMode  int  
 Declare @intAuditMode  int  
 Declare @intTrackChanges int  
  
 Set  @intClientID  = 22054  
 Set  @intJobID    = 3057  
 Set  @intJobRunLogID  = -1  
 Set  @intTestMode   = 1  
 Set  @intAuditMode  = 0  
 Set  @intTrackChanges = 0  
*/  
  
  
Set @varStoredProc = 'sp_TCS_JobLogic_Ally_Payroll_Controls'   
/******************************************************************   
 Get Run Date   
*******************************************************************/   
Set @varLogMsg = 'Get Run Date'   
   
Exec sp_mapGetDBRegValue @intClientID, @intJobID, 'JobRunDate', @vcRegValue OUTPUT   
   
If (@vcRegValue Is Null or IsDate (@vcRegValue) = 0)   
Begin  
 Set @dteRunDate = GetDate()  
End  
Else  
Begin  
 Set @dteRunDate = Convert (DateTime, @vcRegValue)   
End  
  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
/******************************************************************  
  Header Record Mapping  
*******************************************************************/  
Set @varLogMsg = 'Header Record Mapping'   
  
Insert Into DataIOGeneric (  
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
 Field5,  
 Field6,  
 Field7)  
Select Distinct  
 @intJobID,             -- mapJobID  
 @intJobRunLogID,           -- mapJobRunLogID  
 0,               -- mapDirectionFlag  
 @intSystemID,            -- mapSystemID  
 @intClientID,            -- mapClientID  
 'HD',              -- mapRecordType  
 NULL,              -- mapActionCode  
 NULL,              -- mapErrorCode  
 'HD',  
 Replace (Convert (VarChar,@dteRunDate,101),'/',''),  
 Replace (Convert (VarChar,@dteRunDate,108),':',''),  
 'H1',  
 'UE7',  
 Replace (Convert (VarChar,@dteRunDate,101),'/',''),  
 Replace (Convert (VarChar,@dteRunDate,108),':',''),  
 'P',  
 'N' ,  
 'Y'  
  
  
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
If @@ERROR != 0     
Begin  
 Set @intError = 1    
 Goto ERRORHANDLER    
End  

/******************************************************************  
  Mark Records for Exclusion
*******************************************************************/  
Set @varLogMsg = 'Mark Records for Exclusion'   

UPDATE D
SET mapErrorCode = CASE 
					WHEN C.Amount = 'REMOVE' THEN 50 
					ELSE 51 
				   END
FROM DataIOMember D
	INNER JOIN Mapper_RT..AllyEPIPCorrections C
		ON D.SSN = C.SSN
WHERE D.mapJobID = @intJobID

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
If @@ERROR != 0     
Begin  
 Set @intError = 1    
 Goto ERRORHANDLER    
End  

/******************************************************************  
  Detail Record Mapping  
*******************************************************************/  
Set @varLogMsg = 'Detail Record Mapping'   
  
Insert Into DataIOGeneric (  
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
 Field5,  
 Field6,  
 Field7,  
 Field8,  
 Field9,  
 Field10,  
 Field11,  
 Field12,  
 Field13,  
 Field14,  
 Field15,  
 Field16,  
 Field17,  
 Field18,  
 Field19,  
 Field20,  
 Field21)  
Select Distinct  
 @intJobID,             -- mapJobID  
 @intJobRunLogID,           -- mapJobRunLogID  
 0,               -- mapDirectionFlag  
 @intSystemID,            -- mapSystemID  
 @intClientID,            -- mapClientID  
 'DT',              -- mapRecordType  
 NULL,              -- mapActionCode  
 NULL,              -- mapErrorCode  
 R8.PayGroupIdentifier,          -- KeyField1  
 R8.PayGroupIdentifier,          -- KeyField2  
 R8.PayGroupIdentifier,          -- KeyField3  
 'D',              -- Record ID  
 'EPIQBY_UNUM_disability_' + Convert (VarChar(8),@dteRunDate,112) + '_Totals.csv', -- EPIP File Name  
 R8.PayGroupIdentifier,          -- Company Code  
 'UN' + Replace (Convert (VarChar,@dteRunDate,1),'/',''),       -- Batch ID  
 '0',              -- Regular hours  
 '0',              -- Over Time Hours  
 '0',              -- Other hours  
 '0',              -- Regular Earnings  
 '0',              -- Overtime Earnings  
 Sum(CP.ClaimPaymentAmount),         -- Other Earnings  
 '0',              -- Federal Tax  
 '0',              -- Worked State Tax  
 '0',              -- Lived State Tax  
 '0',              -- Worked Local Tax  
 '0',              -- Lived Local Tax  
 '0',              -- Social Security Tax  
 '0',              -- Medicare Tax  
 '0',              -- SUI/SDI Tax  
 '0',              -- Adjust Ded Amount  
 '0',              -- Repl Ded Amount  
 '0'               -- Memo Amount  
From DataIOClaim CL  
Inner Join DataIOClaimPayment CP  
 On CP.mapJobID = @intJobID  
 And CP.ClaimId = CL.ClaimId  
Inner Join DataIOMember ME  
  On CL.SubscriberID = ME.SubscriberID  
  And CL.mapJobID = ME.mapJobID  
Inner Join dwMapRecord8 R8  
 On R8.mapJobId = ME.mapJobId  
 And R8.TaxpayerIdentifier = Replace (ME.SSN,'-','') 
Inner Join DataIOClaimPaymentStatus CPS    
 On CP.mapJobID = CPS.mapJobID    
 And CP.ClaimID = CPS.ClaimID    
 And CP.ClaimPaymentID = CPS.ClaimPaymentID    
-- And CP.ClaimPaymentAmount <> 0  
Where CL.mapJobID = @intJobID  
 And ME.mapErrorCode IS NULL
Group By  
 R8.PayGroupIdentifier  
  
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
If @@ERROR != 0     
Begin  
 Set @intError = 1    
 Goto ERRORHANDLER    
End  

/******************************************************************  
  Make Corrections
*******************************************************************/  
Set @varLogMsg = 'Make Corrections'   
/*
UPDATE D
SET Field10 = CONVERT(DECIMAL(12,2), IsNull (Field10,0)) + a.Amount 
FROM DataIOGeneric D
	INNER JOIN 
	(
		SELECT
			 R8.PayGroupIdentifier
			,SUM(CONVERT(DECIMAL(12,2), C.Amount)) as Amount
		FROM dwMapRecord8 R8  
			INNER JOIN Mapper_RT..AllyEPIPCorrections C
				ON R8.TaxpayerIdentifier = C.ssn2
		WHERE R8.mapJobID = @intJobID
			AND C.Amount <> 'REMOVE'
		GROUP BY R8.PayGroupIdentifier
	) a
	ON D.KeyField1 = a.PayGroupIdentifier
WHERE mapJobID = @intJobID
	AND mapRecordType = 'DT'

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
*/
UPDATE D
SET mapErrorCode = 99
FROM DataIOGeneric D
WHERE mapJobID = @intJobID
	AND mapRecordType = 'DT'
	And Cast (IsNull (D.Field10,0) As Decimal) = 0.00

Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
If @@ERROR != 0     
Begin  
 Set @intError = 1    
 Goto ERRORHANDLER    
End  

/******************************************************************  
 Trailer Record Mapping  
*******************************************************************/  
Set @varLogMsg = 'Detail Record Mapping'   
Declare @count Int,  
  @sumamount Decimal (15,2)  
   
Select  
 @count = Count (*),  
 @sumamount = sum (Cast (Field10 As Decimal (15,2)))  
From DataIOGeneric  
Where  
  mapJobID = @intJobID  
 And mapRecordType = 'DT'  
  
Insert Into DataIOGeneric (  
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
 Field5,  
 Field6,  
 Field7,  
 Field8,  
 Field9,  
 Field10,  
 Field11,  
 Field12,  
 Field13,  
 Field14,  
 Field15,  
 Field16,  
 Field17,  
 Field18,  
 Field19,  
 Field20,  
 Field21)  
Select Distinct  
 @intJobID,             -- mapJobID  
 @intJobRunLogID,           -- mapJobRunLogID  
 0,               -- mapDirectionFlag  
 @intSystemID,            -- mapSystemID  
 @intClientID,            -- mapClientID  
 'TR',              -- mapRecordType  
 NULL,              -- mapActionCode  
 NULL,              -- mapErrorCode  
 'TR',              -- KeyField1  
 'TR',              -- KeyField2  
 'TR',              -- KeyField3  
 'T',              -- Record ID  
 @count,              -- Record Count  
 'UE7',              -- Client Database ID  
 '0',              -- Filler  
 '0',              -- Regular hours  
 '0',              -- Over Time Hours  
 '0',              -- Other hours  
 '0',              -- Regular Earnings  
 '0',              -- Overtime Earnings  
 @sumamount,             -- Other Earnings 10 Default to: Other Earns  
 '0',              -- Federal Tax  
 '0',              -- Worked State Tax  
 '0',              -- Lived State Tax  
 '0',              -- Worked Local Tax  
 '0',              -- Lived Local Tax  
 '0',              -- Social Security Tax  
 '0',              -- Medicare Tax  
 '0',              -- SUI/SDI Tax  
 '0',              -- Adjust Ded Amount  
 '0',              -- Repl Ded Amount  
 '0'               -- Memo Amount  
  
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
If @@ERROR != 0     
Begin  
 Set @intError = 1    
 Goto ERRORHANDLER    
End  
  
/******************************************************************    
Create Message If no records selected otherwise update BatchId in JobsRegistry  
*******************************************************************/    
If (Select count (*) From DataIOGeneric Where mapJobID = @intJobID) = 0  
Begin  
 Set @varLogMsg = 'Create Record for blank report'  
 Insert Into DataIOGeneric (  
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
  Field1)  
 Select Distinct  
  @intJobID,             -- mapJobID  
  @intJobRunLogID,           -- mapJobRunLogID  
  0,               -- mapDirectionFlag  
  @intSystemID,            -- mapSystemID  
  @intClientID,            -- mapClientID  
  'DT',              -- mapRecordType  
  NULL,              -- mapActionCode  
  NULL,              -- mapErrorCode  
  'BlankReport',            -- KeyField1  
  'BlankReport',            -- KeyField2  
  'BlankReport',            -- KeyField3  
  'No Records'            -- Co Code  
  
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))  
End  
  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
  
If @@ERROR != 0     
Begin  
 Set @intError = 1    
 Goto ERRORHANDLER    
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
 Set @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
   
 /*************************************************************************  
  Log Error and Conclude Job Logging to mapDataProcessorMonitor  
 *************************************************************************/  
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0  
  
   
 RAISERROR(@varMessage, 16, 1)  
  
 Return  
  
End  

go
dba.stagetodbo
go
