Create Procedure stage.sp_JobLogic_CocaColaBottling_STD_To_Reed_232 (    
 @intClientID as int,    
 @intJobID as int,    
 @intSystemID as int,    
 @intJobRunLogID as int,    
 @intTestMode as int,    
 @intAuditMode as int,    
 @intTrackChanges as int)    
    
As    
Begin    
    
/******************************************************************    
Purpose : This Proc will run job-specific logic for the Coca Cola Bottling STD Claim Data To Reed    
    
Inputs : ClientID    
JobID    
TestMode    
AuditMode    
TrackChanges    
    
Returns : None    
    
Authors : Larry Huse TASK0263473 
    
History :     
    
Notes :    
    
*******************************************************************/    
 Declare @intError int    
 Declare @varMessage varchar(255)    
 Declare @varSPName varchar(50)    
    
 Declare @varStoredProc varchar(200)    
 Declare @varLogMsg varchar(500)    
 Declare @vcRegValue varchar(255)    
 Declare @RunDate DateTime    
 Declare @NextMonday DateTime    
    
 /*    
 Declare @intClientID int    
 Declare @intJobID int    
 Declare @intJobRunLogID int    
 Declare @intTestMode int    
 Declare @intAuditMode int    
 Declare @intTrackChanges int    
    
 Set @intClientID = 22054    
 SET @intJobID = 3529    
 Set @intSystemID = 3    
 SET @intJobRunLogID = -1    
 SET @intTestMode = 1    
 SET @intAuditMode = 0    
 SET @intTrackChanges = 0    
 */    
    
 Set @varStoredProc = object_name(@@procid) 
    
 Begin Try    
 /******************************************************************    
 Set Run Date, Pay Period Begin Date & Pay Period End Dates    
 *******************************************************************/    
  Set @varLogMsg = 'Set Run Date, Pay Period Begin Date & Pay Period End Dates'    
    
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
    


	select CLI.SubscriberID,
		CLI.ClaimID,
		convert(datetime,max(CLI.BeginRowDate)) as BeginRowDate
	into #ClaimantInfo
	from DataIOClaimantInfo_232 CLI
	where CLI.mapJobID = @intJobID
	and CLI.BeginRowDate < @runDate
	group by CLI.SubscriberID,
		CLI.ClaimID

	select CS.SubscriberID,
		CS.ClaimID,
		convert(datetime,max(CS.BeginRowDate)) as BeginRowDate
	into #ClaimStatus
	from DataIOClaimStatus_232 CS    
   where CS.mapJobID = @intJobID   
   and CS.BeginRowDate < @runDate
   group by CS.SubscriberID,
	CS.ClaimID

	select CS.SubscriberID,
		CS.ClaimID,
		convert(datetime,min(CS.RowCreateDate)) as ClaimStatusEffectiveDate
	into #ClaimStatusDecisionDate
	from DataIOClaimStatus_232 CS    
	  Inner Join carOCIBASClaimStatusMapping M    
	   On M.BASEventCode = CS.ClaimStatusEventCode    
	   And M.BASTypeCode = CS.ClaimStatusTypeCode    
	   And M.BASReasonCode = CS.ClaimStatusReasonCode    
   where CS.mapJobID = @intJobID   
   and (CS.ClaimStatusEventCode = 'OP'
		or M.SIStatusReason like 'Non-Compensable%'
		or M.SIStatusReason like 'Marked Up In Error%')

   group by CS.SubscriberID,
	CS.ClaimID

  /*******************************************************************************************    
  STD Detail Mapping    
  *******************************************************************************************/    
  Set @varLogMsg = 'STD Detail Mapping'    
    
  Insert Into DataIOGenericBAS_232 (    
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
   Field17)    
  Select Distinct    
   @intJobID,               -- mapJobID    
   @intJobRunLogID,             -- mapJobRunLogID    
   0,                  -- mapDirectionFlag    
   @intSystemID,               -- mapSystemID    
   @intClientID,               -- mapClientID    
   'DT',                -- mapRecordType    
   NULL,                -- mapActionCode    
   NULL,                -- mapErrorCode    
   CL.ClaimId,               -- KeyField1    
   CL.ClaimID,               -- KeyField2    
   CL.ClaimID,               -- KeyField3    
   CL.ClaimID,               -- Claim Number        
      Case When CS.ClaimStatusTypeCode = 'ADVPAY'        
     And CS.ClaimStatusEffectiveDate >= @runDate Then 'OP'   
	 when CS.ClaimStatusTypeCode = 'PAYINP'
		then 'OP'     
   Else CS.ClaimStatusEventCode        
   End ,                -- Current Status        
   M.SIStatusReason,             -- Status Reason        
   CONVERT (varchar(25), CS.BeginRowDate, 101) ,       -- Date Status        
   RTRIM(CCS.NameFirst) + ' ' + RTRIM(CCS.NameLast) ,     -- Disability Benefit Specialist Full Name        
   CONVERT (varchar(25), CLI.DisabilityCertifyEndDate,101) ,    -- Approved Through Date        
   RTrim (Me.NameLast) + ', ' + Me.NameFirst,       -- Claimant_Name        
   IsNull (II.EmployeeID,Demo.EmployeeID),              -- Employee ID        
   CONVERT (varchar(25), CLI.DisabilityBeginDate, 101) ,     -- Disability Begin Date        
   CONVERT (varchar(25), case
							when STD.ClaimID is not null
								then
									case  
										When STD.UserEliminationPeriodEndDate is null 
											Then DATEADD(day,1,STD.PlanEliminationPeriodEndDate)     
									Else 
										DATEADD(day,1,STD.UserEliminationPeriodEndDate)        
									end
							when LTD.ClaimID is not null
								then
									case  
										When LTD.UserEliminationPeriodEndDate is null 
											Then DATEADD(day,1,LTD.PlanEliminationPeriodEndDate)     
									Else 
										DATEADD(day,1,LTD.UserEliminationPeriodEndDate)        
									end
    End, 101) ,              -- Benefit Begin Date        
   CONVERT (varchar(25), csDecision.ClaimStatusEffectiveDate, 101) ,    -- Initial Decision Date        
   CONVERT (varchar(25), CLI.PartTimeRTWDate, 101) ,      -- PT RTW Date        
   CONVERT (varchar(25), CLI.FullTimeRTWDate, 101) ,      -- FT RTW Date        
   ME.City ,               -- Residence City        
   ME.State,                  -- Residence State    
   convert(varchar(50),CLI.LastWorkDate ,101), -- Last Worked Date
  case
	when IA.PolicyID = '00207884'
		then 'STD'
	when IA.PolicyID = '00207885'
		then 'LTD'
	end					--Product Identifier
  From DataIOClaim_232 CL    
  Inner Join DataIOMember_232 Me    
   On Me.mapJobId = CL.mapJobId    
   And ME.MemberId = CL.MemberID    
	INNER JOIN DataIOIndividualAgreement_232 IA
		ON CL.ClaimID = IA.ClaimID
		AND CL.SubscriberID = IA.SubscriberID
		AND CL.mapJobID = IA.mapJobID
  Inner Join DataIOClaimantInfo_232 CLI    
   On CLI.SubscriberID = CL.SubscriberID    
   And CLI.ClaimID = CL.ClaimID    
   And CLI.mapJobID = CL.mapJobID    
   inner join #ClaimantInfo CLITemp
	on CLI.SubscriberID = CLITemp.SubscriberID
		and CLI.ClaimID = CLITemp.ClaimID
		and CLI.BeginRowDate = CLITemp.BeginRowDate
  Inner Join DataIOClaimStatus_232 CS    
   On CL.SubscriberID = CS.SubscriberID    
   And CL.ClaimID = CS.ClaimID    
   And CL.mapJobID = CS.mapJobID    
   inner join #ClaimStatus csTemp
	on csTemp.SubscriberID = CL.SubscriberID
		and csTemp.ClaimID = CL.ClaimID
		and csTemp.BeginRowDate = CS.BeginRowDate
   left join #ClaimStatusDecisionDate csDecision
	on csDecision.SubscriberID = CL.SubscriberID
		and csDecision.ClaimID = CL.ClaimID
  Inner Join carOCIBASClaimStatusMapping M    
   On M.BASEventCode = CS.ClaimStatusEventCode    
   And M.BASTypeCode = CS.ClaimStatusTypeCode    
   And M.BASReasonCode = CS.ClaimStatusReasonCode    
	Inner Join carOCIClaimStatusMapping CSM2
		On		CSM2.Typecode = CS.ClaimStatusTypeCode
			And CSM2.ReasonCode = CS.ClaimStatusReasonCode

  left Join DataIOSTDClaimCoverage_232 STD    
   On STD.mapJobId = CL.mapJobId    
   And STD.ClaimId = CL.ClaimId    
  left Join DataIOLTDClaimCoverage_232 LTD    
   On LTD.mapJobId = CL.mapJobId    
   And LTD.ClaimId = CL.ClaimId   
   LEFT JOIN DataIOMember_232 CCS    
   ON CL.UserID = CCS.LoginUserName    
   AND CL.mapJobID = CCS.mapJobID    
  LEFT JOIN basInsuredClaimInfo_232 II    
   ON II.mapJobID = CL.mapJobID    
   AND II.ClaimID = CL.ClaimID    
  Left Join DataIOTCSDemo_232 Demo
	On Demo.mapJobId = CL.mapJobId
	And Demo.EmployeeTaxpayerID = Replace (Me.SSN,'-','')
  Where CL.mapjobId = @intJobID    
	and IA.AdministrationAreaCode != 'LIF'
		And (   CSM2.EventCode In ('OP','NT')
			 or (     CSM2.EventCode   = 'CL'
				 And  Convert (Char(10),CS.BeginRowDate,112) > 
					convert(datetime,Convert (Varchar(25),DATEADD(dd,-7,@runDate),112))))

	--And	(   (ClaimStatusEventCode = 'CL' and convert(datetime,Convert (VarChar(25),CS.BeginRowDate,112)) 
	--	> convert(datetime,Convert (Varchar(25),DATEADD(dd,-7,@runDate),112))    )
	--	 or  (ClaimStatusEventCode = 'OP' And ClaimStatusTypeCode In ( 'PAYINP')))



  -- And ((M.OCICurrentStatus != 'Closed')  
  -- OR M.SIStatusReason in ('Marked Up In Error')    
  -- or convert(datetime,Convert (VarChar(25),CS.RowCreateDate,112)) 
		--> convert(datetime,Convert (Varchar(25),DATEADD(dd,-7,@runDate),112)))     
    
  Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))    
  Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg    
    
		drop table #ClaimStatus
		drop table #ClaimStatusDecisionDate
		drop table #ClaimantInfo


 End Try    
    
 Begin Catch    
  --Get the SP Name 
  Select @varSPName = object_name(@@PROCID)   
    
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

Exec dba.stagetodbo
Go