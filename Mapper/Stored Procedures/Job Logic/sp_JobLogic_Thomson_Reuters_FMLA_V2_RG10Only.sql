Create Procedure stage.sp_JobLogic_Thomson_Reuters_FMLA_V2_RG10Only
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
Purpose	:	This Proc will run job-specific logic for Thomson_Reuters 
JobID	:	6197 & 6248

Inputs	:	ClientID, JobID, TestMode, AuditMode, TrackChanges
Returns	:	None
Authors	:	Séamus Cunningham	11-September-2018
History	:	
Notes	:	FMLA, STD/LTD	
			Rewrite of Core Job logic
			Report Group 10 Only 
			(DataIOFMLPolicyHolderReportGroup.ShortName = 10) 

			Add Registoy Key ReportGroup10Only
*******************************************************************/
Declare @intError		int      
Declare @varMessage    varchar(255)  
Declare @varSPName    varchar(50)    
Declare @varStoredProc  varchar(200) 
Declare @varLogMsg		varchar(500) 
Declare @vcRegValue		varchar(255) 
Declare @dteRunDate		DateTime     
Declare	@iRunLogId		Int
Declare @key     varchar(30)

/*
Declare	@intClientID		int
Declare	@intJobID			int
Declare	@intJobRunLogID		int
Declare	@intTestMode		int
Declare	@intAuditMode		int
Declare	@intTrackChanges	int

Set 	@intClientID		= 22028
SET		@intJobID 			= 6197
SET		@intJobRunLogID		= -1
SET		@intTestMode 		= 1
SET		@intAuditMode		= 0
SET		@intTrackChanges	= 0
*/

Begin Try
Set @varStoredProc	= OBJECT_NAME(@@PROCID)

/******************************************************************
	Get RestoreArchiveFromLoadLogID
*******************************************************************/	
Set @varLogMsg = 'Get RestoreArchiveFromLoadLogID: '	

Exec sp_mapGetDBRegValue @intClientID, 
						@intJobID, 
						'RestoreArchiveFromLoadLogID',
						@vcRegValue OUTPUT
									
If (@vcRegValue Is Null)
Begin
	Set @iRunLogId = -1
End
Else
Begin
	Set @iRunLogId = Convert (Int, @vcRegValue)
End

Set @vcRegValue = NULL

Set @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar,@iRunLogId)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************                                                                   
  Set Run Date                                                                                                      
*******************************************************************/ 
Set @varLogMsg = 'Set Run Date: '                                                                                                       
                    
Exec sp_mapGetDBRegValue @intClientID,                                         
      @intJobID,                                                                                                       
	  'JobRunDate',                                                                               
      @vcRegValue OUTPUT                                                                                                      
                                                
If (@vcRegValue Is Null or IsDate(@vcRegValue) = 0)    
Begin                                                            
 Set @dteRunDate = GetDate()                                                                                                      
End                                                                                                      
Else                                                                                            
Begin                                    
 Set @dteRunDate = Convert (DateTime, @vcRegValue)                          
End                    
                                                    
SET @vcRegValue = NULL                                                                                                      

SET @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar(8), @dteRunDate, 112)                 
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/******************************************************************                                                                   
  Set ReportGroup10Only                                                                                                     
*******************************************************************/ 
Set @varLogMsg = 'Set Report Group10 Only'                                                                                                       

Declare @ReportGroup10Only as int = 0
                    
Exec sp_mapGetDBRegValue @intClientID,                                         
      @intJobID,                                                                                                       
	  'ReportGroup10Only',                                                                               
      @vcRegValue OUTPUT    

If (@vcRegValue Is Null)    
Begin                                                            
 Set @ReportGroup10Only = 0                                                                                                      
End                                                                                                      
Else                                                                                            
Begin                                    
 Set @ReportGroup10Only = 1                                               
End                    
                                                    
SET @vcRegValue = NULL                                                                                                      

SET @varLogMsg = @varLogMsg + ': ' + Cast (@ReportGroup10Only as VarChar)
                                                                                                                             
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get Employee Information from TCSIndividualInfo  
***************************************************/
Set @varLogMsg = 'Get Employee Information from TCSIndividualInfo'      

Select

	Ev.EventID
	,TCS.EmployeeID
	,EMP.LastName													-- EMPLOYEE LAST				(Field3)
	,EMP.FirstName													-- EMPLOYEE FIRST				(Field4)
	,TCS.WorkLocationJurisdictionCode								-- WORK_STATE					(Field5)
	,EMP.TaxPayerID
	,ROW_NUMBER() OVER(PARTITION BY Ev.EventID,TCS.TaxpayerID ORDER BY TCS.BeginRowDate DESC) AS RowNumber
	
	,RG.ShortName as RG_ShortName
	,RG.LongName as RG_LongName
	

Into #EmployeeInfo
FROM DataIOFMLEvent Ev        
 
	JOIN DataIOFMLEmployee Emp                
	ON Emp.mapJobID   = Ev.mapJobID      
	AND emp.mapJobRunLogID = ev.mapJobRunLogID                                                                           
	And  Emp.PartyID   = Ev.EmployeePartyID    
	
  LEFT JOIN tcsIndividualInfo TCS
  ON TCS.mapJobID   = Ev.mapJobID  
  and TCS.TaxpayerID = EMP.TaxPayerID	
 
   LEFT JOIN DataIOFMLPolicyHolderReportGroup RG
   ON RG.mapJobID   = Emp.mapJobID 
   and RG.ReportGroupId = Emp.ReportGroupId

where
	Ev.MapJobID = @intJobID 
	-- and RG.ShortName = 10  

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Delete Employee Information from #EmployeeInfo (By Report Group)   
***************************************************/
Set @varLogMsg = 'Delete Employee Information from #EmployeeInfo (By Report Group)  '      

if isnull(@ReportGroup10Only,0) = 0 Begin 
	Delete from #EmployeeInfo Where isnull(RG_ShortName,'') = 10
End Else Begin
	Delete from #EmployeeInfo Where isnull(RG_ShortName,'') <> 10
End

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get Latest Reduced Hours  
***************************************************/
Set @varLogMsg = 'Get Latest Reduced Hours'  

select Distinct 
	Ev.EventID,	
	Max(Lv.PeriodID) as PeriodID

into #LatestReducedLeaves
From DataIOFMLEvent Ev

	JOIN DataIOFMLLeave Lv           
	ON Lv.mapJobID = Ev.mapJobID                                                                   
	AND Lv.EventID = Ev.EventID  

	Join DataIOFMLLeaveProtectionStatus LPPS		 
	On Lv.mapJobId = LPPS.mapJobId
	And Lv.EventID  = LPPS.EventID
	And Lv.PeriodID = LPPS.PeriodID

	Left Join DataIOFMLRefLeaveProtectionType LPT  
	ON LPT.mapJobID = LPPS.mapJobId     
	And LPT.mapJobRunLogID = lpps.mapjobrunlogid      
	And LPT.ProtectionTypeID = LPPS.ProtectionTypeID   

	Left Join DataIOFMLRefProtectionStatusReason LPSR
	on 	LPSR.mapJobID = LPPS.mapJobID  
	and LPSR.ID = LPPS.ProtectionStatusReasonID
	and LPSR.StatusID = LPPS.ProtectionStatusID
	 
where 
	Ev.MapJobID = @intJobID  
	and Lv.CurrentStatus = 'APPROVED'						/*Approved Leave*/
	and Lv.PeriodTypeCode = 'RED'							/*Reduced Leave*/
	and LPPS.ProtectionStatusDescription Like 'APPROVED%'		/*Approved Protection*/

Group by Ev.EventID

Select 
	Lv.EventID,		
	Lv.PeriodID,
	Lv.HoursPerWeekScheduledOffQuantity			as REDUCED_HOURS
into #ReducedHours 
From DataIOFMLLeave Lv           
	
--	JOIN #LatestReducedLeaves RL
--	ON RL.EventID = Lv.EventID  
--	And RL.PeriodID = Lv.PeriodID 

Where
	Lv.MapJobID = @intJobID
	
Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get Last Reported Closed EndDates - Used to track ReOpen
***************************************************/
Set @varLogMsg = 'Get Last Reported Closed EndDates - Used to track ReOpen'  

Select KeyField1 as EventID, Max(CAst(Field10 as Date)) as EndDate
Into #LastReportedClosed
From ArchiveDataIOGenericFMLAHistory
Where MapJobID = @intJobID
and MapArchiveisCurrent =1 
and KeyField3 Like '%Closed%'
and mapErrorCode is null
Group by KeyField1

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get STD Claim - Approved (BAS DATA)
***************************************************/

Set @varLogMsg = 'Get STD Claim - Approved (BAS DATA)'  

		    Select Distinct
				Lv.mapJobID,
                Lv.EventID,
                Lv.PeriodID,
                Max (STD.ClaimID) as ClaimID,
                Max (Case  When CS.ClaimId Is Not Null And CLI.ClaimId Is Not Null  Then 'Approved' Else Lv.CurrentStatus End) As LeaveStatus
			into #STDClaim
            From DataIOFMLLeave Lv
     Inner Join DataIOFMLEvent Ev
                  On    Ev.mapJobId = Lv.mapJobId
                  And Ev.EventId = Lv.EventId
            Inner Join DataIOFMLEventSTDClaim STD
                  On    STD.mapJobId = Lv.mapJobId
                  And   STD.EventId = Lv.EventId
            Inner Join DataIOFMLRefLeaveClassification CL
                  On    CL.mapJobId = Lv.mapJobId
                  And CL.ClassificationID = Lv.ClassificationID
            Inner Join DataIOClaim CLM
                  On    CLM.mapjobid = Lv.mapJobId
                  And   CLM.ClaimId = STD.ClaimId
            Left Join dataioclaimstatus CS
                  On    CS.mapjobid = Lv.mapJobId
                  And   CS.ClaimId = STD.ClaimId
                  And CS.BeginRowDate <= Lv.EndDate
                  And CS.EndRowDate >= Lv.BeginDate
                  And CS.ClaimStatusTypeCode     = 'PAYINP'
            Left Join DataIOClaimantInfo CLI
                  On    CLI.mapJobID = STD.mapJobID
                  And   CLI.ClaimID = STD.ClaimID
                  And CLI.DisabilityCertifyEndDate >= Lv.EndDate
            Where Lv.mapJobID = @intJobID
                  And CL.LongDescription Like '%STD%'
                  And CLM.AdminAreaCode In ('STD','SIS')
            Group By
				Lv.mapJobID,
                Lv.EventID,
                Lv.PeriodID 

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/***************************************************
Get STD Claim - Closed and MAX duration reached (BAS DATA) 
***************************************************/

Set @varLogMsg = 'Get STD Claim - Closed and MAX duration reached (BAS DATA) '  

Select Distinct
	Lv.mapJobID,
    Lv.EventID,
    Lv.PeriodID,
    Max (STD.ClaimID) as ClaimID,
	Max (CLM.SubscriberID) as SubscriberID,
    Max (Case  When CS.ClaimId Is Not Null And CLI.ClaimId Is Not Null  Then 'Approved' Else Lv.CurrentStatus End) As LeaveStatus

into #STD_MAXED

From DataIOFMLLeave Lv
Inner Join DataIOFMLEvent Ev
        On    Ev.mapJobId = Lv.mapJobId
        And Ev.EventId = Lv.EventId
Inner Join DataIOFMLEventSTDClaim STD
        On    STD.mapJobId = Lv.mapJobId
        And   STD.EventId = Lv.EventId
Inner Join DataIOFMLRefLeaveClassification CL
        On    CL.mapJobId = Lv.mapJobId
        And CL.ClassificationID = Lv.ClassificationID
Inner Join DataIOClaim CLM
        On    CLM.mapjobid = Lv.mapJobId
        And   CLM.ClaimId = STD.ClaimId

Inner Join  DataIOclaimstatus CS						
        On  CS.mapjobid = Lv.mapJobId
        And CS.ClaimId = STD.ClaimId
		AND CS.ClaimStatusEventCode = 'CL' 
		AND CS.EndRowDate = '9999-12-31 23:59:59.990'
		And CS.ClaimStatusTypeCode  in ('TERM')
--		And CS.ClaimStatusTypeCode  in ('TERM', 'PAYINP', 'ADVPAY')
		AND CS.ClaimStatusReasonCode = '183'

Left Join DataIOClaimantInfo CLI
        On  CLI.mapJobID = STD.mapJobID
        And CLI.ClaimID = STD.ClaimID
        And CLI.DisabilityCertifyEndDate >= Lv.EndDate
		
Where Lv.mapJobID = @intJobID
        And CL.LongDescription Like '%STD%'
        And CLM.AdminAreaCode In ('STD','SIS')

Group By
	Lv.mapJobID,
    Lv.EventID,
    Lv.PeriodID, 
	CLM.SubscriberID

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get LTD Claim - Approved (BAS DATA)
***************************************************/
Set @varLogMsg = 'Get LTD Claim - Approved (BAS DATA)'  

Select Distinct
				CL.mapJobID,
                Replace (Me.SSN,'-','') As SSN,
                CLI.LastWorkDate,
				CL.ClaimID,
                'APPROVED' as LTD_Status,
				EI.EventID,
				CLI.DisabilityBeginDate
Into #TmpLTDClaims
From DataIOClaim CL
Inner Join DataIOClaimantInfo CLI
   On  CLI.SubscriberID = CL.SubscriberID
                And CLI.ClaimID = CL.ClaimID
                And CLI.mapJobID = CL.mapJobID
Inner Join DataIOMember ME
                On  ME.SubscriberID = CL.SubscriberID
                And ME.mapJobID = CL.mapJobID
Inner JOIN DataIOLTDClaimCoverage LTD        
		  On CL.ClaimID = LTD.ClaimID    
		  AND CL.mapJobID = LTD.mapJobID

Left Join DataIOClaimStatus CS
        On    CS.mapjobid = CL.mapJobId
        And   CS.ClaimId = LTD.ClaimId
 
Join #EmployeeInfo EI
	ON  Replace (Me.SSN,'-','') = EI.TaxPayerID

Where CL.mapJobID = @intJobID
                And CL.AdminAreaCode = 'LTD'
				AND (ClaimStatusTypeCode = 'Advpay' or ClaimStatusTypeCode = 'PAYINP') 

Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get LTD Claim - Pending (BAS DATA)
***************************************************/

Select DISTINCT 

	CL.mapJobID,
	CL.ClaimID, 
	CL.AdminAreaCode, 

	ISNULL(DATEADD(DAY,1,LTD.UserEliminationPeriodEndDate),DATEADD(DAY,1,LTD.PlanEliminationPeriodEndDate)) as EliminationPeriodEndDate,

	MEM.SubscriberID,
	RTRIM(MEM.NameLast) as NameLast,
	RTRIM(MEM.NameFirst) as NameFirst

Into #LTD_Pending 

From DataIOClaim CL 
 
	INNER JOIN  DataIOLTDClaimCoverage LTD              
	ON  CL.mapJobID = LTD.mapJobID
	AND CL.ClaimID = LTD.ClaimID   

	INNER JOIN DataIOClaimStatus CS              
	ON  CL.mapJobID = CS.mapJobID
	AND CL.ClaimID = CS.ClaimID    
	AND CS.ClaimStatusEventCode = 'OP' 
	AND CS.EndRowDate = '9999-12-31 23:59:59.990'

	INNER JOIN DataIOMember MEM            
    ON  CL.mapJobID = MEM.mapJobID  
	AND CL.MemberID = MEM.MemberID  
	
	Left Join #TmpLTDClaims LTD_A		/* Used to check Claim in not in the Approved LTD LIST */ 
	ON  LTD_A.mapJobID = CL.mapJobID  
	AND LTD_A.ClaimID = CL.ClaimID   

where 
	CL.mapJobID = @intJobID 
	AND CL.mapErrorCode IS NULL 
	AND LTD_A.ClaimID is Null       /* check Claim in not in the Approved LTD LIST */              


/***************************************************
Get Leave Absence Type
***************************************************/

Set @varLogMsg = 'Get Leave Absence Type' 

select Distinct 
	Ev.EventID,	
	Lv.PeriodID,
	Lv.CurrentStatus as       CurrentLeaveStatus,
	Lv.PeriodTypeCode,

	RSN.CategoryDescription as RSN_CategoryDescription,
	RSN.ShortDescription	as RSN_ShortDescription,
	RSN.LongDescription		as RSN_LongDescription,
	RSN.ReportDescription	as RSN_ReportDescription,

	LPT.ShortDescription			as LP_ShortDescription, 
	LPT.LongDescription				as LP_LongDescription, 
	--LPPS.ProtectionTypeID,
	--LPPS.ProtectionStatusID,	
	LPPS.ProtectionStatusDescription,
	--LPPS.ProtectionStatusReasonID,	
	LPSR.ShortDescription			as Staus_ShortDescription,	
	LPSR.LongDescription			as Staus_LongDescription,

	STDC.ClaimId, 
	STDC.LeaveStatus as STDCLaim_LeaveStatus,
		
	LTD.ClaimId as LTD_ClaimId,
	LTD.LTD_Status,
	
	CL.LongDescription as RefLC,

	CASE 
		When Lv.CurrentStatus = 'PENDING'																							THEN 'USA-Pending Leave'
		
		When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%'  and Lv.PeriodTypeCode =  'FULL'		THEN 'USA-Short Term Disability'
		When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%'   and Lv.PeriodTypeCode =  'INT'		THEN 'USA-Short Term Disability'
		When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%'   and Lv.PeriodTypeCode =  'RED'		THEN 'USA-Short Term Disability Partial Return to Work'
				
		WHEN LPT.ShortDescription IN ('Paid Military NG','Paid Military Guild')		and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'USA-Military'
		WHEN LPT.ShortDescription IN ('Personal Non-Guild','Personal Leave Guild')  and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'USA-Personal Leave'
		WHEN LPT.ShortDescription IN ('Paid Parental-NG','Pd Parent New EE NG')		and LPPS.ProtectionStatusDescription Like 'APPROVED%' and LV.PeriodTypeCode <> 'INT' THEN 'USA-Parental Leave' 
		WHEN LPT.ShortDescription IN ('SF PPLO')									and LPPS.ProtectionStatusDescription Like 'APPROVED%' and LV.PeriodTypeCode <> 'INT' THEN 'USA-Employer Paid State Family Leave'
		--USA-Intermittent Employer Paid State Family Leave
		WHEN LPT.ShortDescription in ('Unpaid Parental - NG')						and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'USA-Unpaid Parental Leave'	
		WHEN LPT.ShortDescription in ('NY DBL/PFL Combined')						and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'USA-Unpaid Leave'	
		WHEN LPT.ShortDescription IN ('Paid Parental-NG','Pd Parent New EE NG')		and LPPS.ProtectionStatusDescription Like 'APPROVED%' and LV.PeriodTypeCode = 'INT' THEN 'USA-Intermittent Parental Leave' 

		--USA-Administrative Leave
	
		-- Clarify 
		--WHEN LPT.ShortDescription Like ('ADA%')										and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'USA-Administrative Partial Return to Work'

		WHEN LPT.ShortDescription in ('Military Svc Guild', 'Military Non-Guild')	and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'USA-Military Unpaid'	
		WHEN LPT.ShortDescription in ('Paid Parental-Guild')						and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'USA-Guild Parental Leave'
 		WHEN LPT.ShortDescription in ('Parental Leave-Guild','Parental Ext-Guild')	and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'USA-Unpaid Guild Parental Leave'
		WHEN LPT.ShortDescription in ('FMLA') 										and LPPS.ProtectionStatusDescription Like 'APPROVED%' and LV.PeriodTypeCode <> 'INT' THEN 'USA-FMLA/DP'

		WHEN LPT.ShortDescription IN ('Sabbatical Leave')							and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'USA-Sabbatical/Educational'	

		-- Clarify 
		WHEN LPT.ShortDescription in ('Paid Mil Guild Trng')						and LPPS.ProtectionStatusDescription Like 'APPROVED%' Then 'USA-Military'

		-- Clarify 
		WHEN LPT.ShortDescription in ('MN MILITARY EVENT','MN MILITARY INJURY')		and LPPS.ProtectionStatusDescription Like 'APPROVED%' Then 'USA-Military Unpaid'

 		ELSE '>>>>> ' + LPT.ShortDescription 
	END as REF,

	CASE 

		When Lv.CurrentStatus = 'PENDING'																							THEN 'ZZ'
		
		When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%' and Lv.PeriodTypeCode =  'FULL'	THEN 'BB'
		When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%' and Lv.PeriodTypeCode =  'RED'	THEN 'BB'
		When STDC.LeaveStatus = 'Approved' and LPPS.ProtectionStatusDescription Like 'APPROVED%' and Lv.PeriodTypeCode =  'INT'	THEN 'BB'

		WHEN LPT.ShortDescription IN ('Paid Military NG','Paid Military Guild')		and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'CC'
		WHEN LPT.ShortDescription IN ('Personal Non-Guild','Personal Leave Guild')  and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'DD'
		WHEN LPT.ShortDescription IN ('Paid Parental-NG','Pd Parent New EE NG')		and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'EE' 
		WHEN LPT.ShortDescription IN ('SF PPLO')									and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'FF'
		--USA-Intermittent Employer Paid State Family Leave
		WHEN LPT.ShortDescription in ('Unpaid Parental - NG')						and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'GG'	
		WHEN LPT.ShortDescription in ('NY DBL/PFL Combined')						and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'ZZ'		
		--USA-Intermittent Parental Leave
		--USA-Administrative Leave
	
		-- Clarify 
		--WHEN LPT.ShortDescription Like ('ADA%')										and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'HH'

		WHEN LPT.ShortDescription in ('Military Svc Guild', 'Military Non-Guild')	and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'II'	
		WHEN LPT.ShortDescription in ('Paid Parental-Guild')						and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'JJ'
 		WHEN LPT.ShortDescription in ('Parental Leave-Guild','Parental Ext-Guild')	and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'KK'
		WHEN LPT.ShortDescription in ('FMLA')										and LPPS.ProtectionStatusDescription Like 'APPROVED%' and LV.PeriodTypeCode <> 'INT' THEN 'LL'
		WHEN LPT.ShortDescription IN ('Sabbatical Leave')							and LPPS.ProtectionStatusDescription Like 'APPROVED%' THEN 'MM'	

		-- Clarify 
		WHEN LPT.ShortDescription in ('Paid Mil Guild Trng')						and LPPS.ProtectionStatusDescription Like 'APPROVED%' Then 'NN'
		-- Clarify 
		WHEN LPT.ShortDescription in ('MN MILITARY EVENT','MN MILITARY INJURY')		and LPPS.ProtectionStatusDescription Like 'APPROVED%' Then 'OO'

 		ELSE 'ZZ'
	END As OrderNum 

	,Convert(VarChar(10),Cast(LV.BeginDate AS DATETIME),101)		AS FIRST_DAY_OF_LEAVE			              
	,Convert(VarChar(10),Cast(LV.EndDate AS DATETIME),101)       	AS ESTIMATED_LAST_DATE_OF_LEAVE	         
	,Convert(VarChar(10),Cast(EV.LastWorkDate AS DATETIME),101)		AS LAST_DAY_WORKED	
	 ,CASE 
		WHEN EV.RTWDateTypeCode = 'C'
		THEN Convert(VarChar(10),Cast(EV.RTWDate AS DATETIME),101)	                                                                 
		END															AS CONFIRMED_RTW_DATE

	,Case 
		When EV.OpenLeaveIndicatorCode = 'O' then 'Open'
		When EV.OpenLeaveIndicatorCode = 'C' then 'Closed'
		Else EV.OpenLeaveIndicatorCode End as OpenLeaveIndicatorCode


	,Lv.HoursPerWeekScheduledOffQuantity
	
into #T1
From DataIOFMLEvent Ev

Left JOIN DataIOFMLLeave Lv           
	ON Lv.mapJobID = Ev.mapJobID                                                                   
	AND Lv.EventID = Ev.EventID  

Left Join DataIOFMLLeaveProtectionStatus LPPS		 
	On Lv.mapJobId = LPPS.mapJobId
	And Lv.EventID  = LPPS.EventID
	And Lv.PeriodID = LPPS.PeriodID

Left  Join DataIOFMLRefLeaveClassification CL                                                            
  ON CL.mapJobId = Lv.mapJobId             
  AND CL.ClassificationID = Lv.ClassificationID

Left Join DataIOFMLRefLeaveProtectionType LPT  
	ON LPT.mapJobID = LPPS.mapJobId     
	And LPT.mapJobRunLogID = lpps.mapjobrunlogid      
	And LPT.ProtectionTypeID = LPPS.ProtectionTypeID   

Left Join DataIOFMLRefProtectionStatusReason LPSR
	on 	LPSR.mapJobID = LPPS.mapJobID  
	and LPSR.ID = LPPS.ProtectionStatusReasonID
	and LPSR.StatusID = LPPS.ProtectionStatusID

Left Join #STDClaim STDC 
	on STDC.mapJobID =  Ev.mapJobID 
	And Lv.EventID  = STDC.EventID
	And Lv.PeriodID = STDC.PeriodID

Left Join #TmpLTDClaims LTD
	On LTD.EventID = Ev.EventID
     And ABS (DateDiff (day,LTD.LastWorkDate,Ev.LastWorkDate)) < 7

Left Join DataIOFMLRefReasonForLeave RSN
	On	RSN.ID = Ev.ReasonForLeaveID
	And	RSN.mapJobID = Ev.mapJobId

where Ev.MapJobID = @intJobID  

Order by Ev.EventID, Lv.PeriodID, OrderNum

-----------------------------------------
--  Get RowNumber by EventID - PeriodID 
-----------------------------------------
Select 
	Cast(Ta.FIRST_DAY_OF_LEAVE as Date) as OrderDate, 
	ROW_NUMBER() OVER(PARTITION BY Ta.EventID,Ta.PeriodID ORDER BY Ta.OrderNum ASC) AS RowNumber,
	Ta.EventID,	
	Ta.PeriodID,
	Ta.PeriodTypeCode,
	Ta.REF
	,Ta.RSN_ShortDescription
	,Ta.FIRST_DAY_OF_LEAVE
	,Ta.ESTIMATED_LAST_DATE_OF_LEAVE
	,Ta.LAST_DAY_WORKED
	,Ta.CONFIRMED_RTW_DATE
	,Ta.OpenLeaveIndicatorCode

	,Ta.LTD_ClaimId
	,Ta.LTD_Status
	,Case When RefLC Like '%WC%' then 'Y' Else 'N' End as WORK_RELATED_INDICATOR
into #T2
From #T1 Ta
Where OrderNum <> 'ZZ'
Order by Ta.EventID, cast(Ta.FIRST_DAY_OF_LEAVE as Date), Ta.PeriodID

-----------------------------------------
--  Get Grouping by Ref + Continous/non-continous
-----------------------------------------
Select
	T.*, 
	ROW_NUMBER() OVER(PARTITION BY T.EventID  ORDER BY Cast(T.FIRST_DAY_OF_LEAVE as Date), T.PeriodID ASC ) - 
	ROW_NUMBER() OVER(PARTITION BY T.EventID, 
	Case when T.PeriodTypeCode = 'RED'	Then Cast(T.PeriodID as Varchar) Else '' End + T.REF  + Case when Cont1.EventID is not null then 'Yes' Else cast(T.PeriodID as Varchar) End  
	+ Case when Cast(isnull(LRC.EndDate,'9999-12-31') as Date) < Cast(T.FIRST_DAY_OF_LEAVE as Date) Then 'ReOpen' Else '' End
	ORDER BY Cast(T.FIRST_DAY_OF_LEAVE as Date) ASC ) AS GroupNumber
into #T3
from #T2 T

	Left Join #LastReportedClosed LRC
		On LRC.EventID = T.EventID

	Left Join  #T2 as Cont1 On
		Cont1.EventID = T.EventID
	and Cont1.REF = T.REF
	and (
		Dateadd(day,1,Cast(Cont1.ESTIMATED_LAST_DATE_OF_LEAVE as Date)) = Cast(T.FIRST_DAY_OF_LEAVE as Date)
		or
		Dateadd(day,1,Cast(T.ESTIMATED_LAST_DATE_OF_LEAVE as Date)) = Cast(Cont1.FIRST_DAY_OF_LEAVE as Date)
		)
	and Cont1.RowNumber = 1
Where  T.RowNumber = 1		 
Order by T.EventID, T.OrderDate, T.PeriodID

-----------------------------------------
--  Get Final Output
-----------------------------------------
Select 
	
	T.EventID																as KeyField1, 
	Case 
		when T.PeriodTypeCode = 'FULL'	Then 'C'
		when T.PeriodTypeCode = 'INT'	Then 'I'    
		when T.PeriodTypeCode = 'RED'	Then 'R' 
		Else T.PeriodTypeCode End + '-' + T.REF								as KeyField2,

	Cast(Min(T.PeriodID) as Varchar) + '-' + T.OpenLeaveIndicatorCode		as KeyField3,

	Rtrim(isnull(EI.EmployeeID,'')) as EmployeeID,	
	EI.TaxPayerID,
	EI.LastName,
	EI.FirstName,
	EI.WorkLocationJurisdictionCode,
	T.EventID, 
	Min(T.PeriodID) as PeriodID, 

	Case 
		when T.PeriodTypeCode = 'FULL'	Then 'C'
		when T.PeriodTypeCode = 'INT'	Then 'I'    
		when T.PeriodTypeCode = 'RED'	Then 'R' 
	Else T.PeriodTypeCode End as PeriodTypeCode,
	 
	T.REF, 
	T.RSN_ShortDescription,

	max(LTD_ClaimId) as LTD_ClaimId,
	Min(Cast(T.FIRST_DAY_OF_LEAVE as Date)) as FIRST_DAY_OF_LEAVE , 
	Max(Cast(T.ESTIMATED_LAST_DATE_OF_LEAVE as Date)) as ESTIMATED_LAST_DATE_OF_LEAVE, 
	Max(Cast(T.LAST_DAY_WORKED as Date)) as LAST_DAY_WORKED,
	Max(T.CONFIRMED_RTW_DATE) 	AS CONFIRMED_RTW_DATE, 
	
	T.OpenLeaveIndicatorCode as Status, 
	Max(RH.REDUCED_HOURS) as REDUCED_HOURS,
	T.WORK_RELATED_INDICATOR

into #T4
From #T3 T

Left Join #ReducedHours RH
	ON RH.EventID = T.EventID  
	And RH.PeriodID = T.PeriodID 

Join #EmployeeInfo EI
	ON EI.EventID = T.EventID 

Where 
	T.RowNumber = 1
	and not (REF = 'USA-Short Term Disability' and PeriodTypeCode = 'INT')

Group by 	T.RSN_ShortDescription,EI.EmployeeID,EI.TaxPayerID,EI.LastName,EI.FirstName,EI.WorkLocationJurisdictionCode,T.EventID, PeriodTypeCode, REF, T.OpenLeaveIndicatorCode,GroupNumber 
			,case when T.PeriodTypeCode = 'INT' then FIRST_DAY_OF_LEAVE else null end, T.WORK_RELATED_INDICATOR

Order by	EI.EmployeeID,T.EventID, CONVERT(VARCHAR(10), Min(cast(T.FIRST_DAY_OF_LEAVE as Date)), 112)

---------------------------------------------------------------------------------------------
Drop Table #T1
Drop Table #T2
Drop Table #T3

--Set @varLogMsg = @varLogMsg + ' - Record Count: ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg
---------------------------------------------------------------------------------------------

/******************************************************************  
	Header Record Mapping  
*******************************************************************/  
Set @varLogMsg = 'Header Record Mapping'   

Select @key = 'H'

Insert Into DataIOGenericFMLA (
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
	Field3)
Select Distinct
	@intJobID,														-- mapJobID  
	@intJobRunLogID,												-- mapJobRunLogID  
	0,																-- mapDirectionFlag 
	@intSystemID,													-- mapSystemID  
	@intClientID,													-- mapClientID  
	'HD',															-- mapRecordType  
	NULL,															-- mapActionCode  
	NULL,															-- mapErrorCode 
	@key,															-- KeyField1  
	@key,															-- KeyField2  
	@key,															-- KeyField3
	'H',															-- RecordType
	'06957_AMT_WORKDAY_EXTRACT',									-- File ID
	Convert(VarChar(10), @dteRunDate, 101)							-- Run Date


Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg

/***************************************************
Get Main Output (NON-LTD)
***************************************************/
Set @varLogMsg = 'Get Main Output (NON-LTD)'  
                                
INSERT INTO DataIOGenericFMLA (                           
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
 Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                                            
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)            
 Field5,						-- WORK_STATE    (Field5)                                                         
 Field6,                        -- LEAVE_ID     (Field6)    
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                         
 Field8,                    -- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                                                                
 Field10,						-- LESTIMATED LAST DATE OF LEAVE (Field10)                                          
 Field11,                       -- LAST DAY WORKED   (Field11)                   
 Field12,						-- CONFIRMED RTW DATE    (Field12)         
 Field13,                       -- STATUS     (Field13)        
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15                       -- WORK RELATED INDICATOR   (Field15)   
 ,Field61						-- Track RSN_ShortDescription   
 )

 Select Distinct
	@intJobID,														-- mapJobID           
	@intJobRunLogID,												-- mapJobRunLogID 
	0,																-- mapDirectionFlag   
	@intSystemID,													-- mapSystemID                     
	@intClientID,													-- mapClientID                    
	'D',															-- mapRecordType        
	NULL,															-- mapActionCode                          
	NULL,															-- mapErrorCode   

	T.KeyField1														as Keyfield1,
	T.KeyField2														as Keyfield2,
	T.KeyField3														as Keyfield3,

	Null,																	-- ADD/CORRECT  (Field1)   
	EI.EmployeeID,															-- EMPLOYEE ID   (Field2) 
	EI.LastName,															-- EMPLOYEE LAST (Field3)  
	EI.FirstName,															-- EMPLOYEE FIRST   (Field4)    
	EI.WorkLocationJurisdictionCode,										-- WORK_STATE    (Field5)   
	T.EventID,																-- LEAVE_ID     (Field6) 												

	Case 
		when T.PeriodTypeCode = 'FULL'	Then 'C'
		when T.PeriodTypeCode = 'INT'	Then 'I'    
		when T.PeriodTypeCode = 'RED'	Then 'R' 
	Else T.PeriodTypeCode End as PeriodTypeCode,							-- LEAVE_TYPE   (Field7) 
	 
	T.REF,															 		-- LEAVE OF ABSENCE TYPE  (Field8) 
	
	Convert(VarChar(10),Cast(T.FIRST_DAY_OF_LEAVE as Date),101)				as FIRST_DAY_OF_LEAVE , 
	Convert(VarChar(10),Cast(T.ESTIMATED_LAST_DATE_OF_LEAVE as Date),101)	as ESTIMATED_LAST_DATE_OF_LEAVE, 
	Convert(VarChar(10),Cast(T.LAST_DAY_WORKED as Date),101)				as LAST_DAY_WORKED,

	Convert(VarChar(10),Cast(T.CONFIRMED_RTW_DATE as Date),101) 			as CONFIRMED_RTW_DATE,  
	
	T.Status																as Status, 
	RH.REDUCED_HOURS														as REDUCED_HOURS,
	T.WORK_RELATED_INDICATOR
	,T.RSN_ShortDescription
From #T4 T

Left Join #ReducedHours RH
	ON RH.EventID = T.EventID  
	And RH.PeriodID = T.PeriodID 

Join #EmployeeInfo EI
	ON EI.EventID = T.EventID 
	and EI.RowNumber = 1

--Where LTD_ClaimId is null

--Group by 	EI.EmployeeID,EI.LastName,EI.FirstName,EI.WorkLocationJurisdictionCode,T.EventID, PeriodTypeCode, REF, OpenLeaveIndicatorCode, GroupNumber
--Order by	EmployeeID,EventID, CONVERT(VARCHAR(10), cast(FIRST_DAY_OF_LEAVE as Date), 112)

Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*************************************************************************                                      
#001. Create Closed Records for Open(with a Confirmed Return to Work Date).                        
Notes:                                                                                    
*************************************************************************/ 
Set  @varLogMsg = 'Create Closed Records for Open(with a Confirmed Return to Work Date)' 

INSERT INTO DataIOGenericFMLA (                        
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
 Field1,                        -- ADD/CORRECT  (Field1)   
 Field2,						-- EMPLOYEE ID   (Field2)             
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,						-- EMPLOYEE FIRST   (Field4)
 Field5,                        -- WORK STATE    (Field5)                                     
 Field6,                        -- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE   (Field7)    
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)    
 Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                                                                
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                
 Field11,						-- LAST DAY WORKED   (Field11)  
 Field12,						-- CONFIRMED RTW DATE    (Field12)    
 Field13,                       -- STATUS     (Field13)            
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field40,
 Field50,
 Field61	
 )
 SELECT DISTINCT
	 D1.mapJobID,         
	 D1.mapJobRunLogID,                                         
	 D1.mapDirectionFlag,                                  
	 D1.mapSystemID,                                                                                        
	 D1.mapClientID,                                                                                               
	 D1.mapRecordType,         
	 Case When isnull(D2.KeyField3,'') = ''  then 'N' Else 'C' END,        
	 D1.mapErrorCode,        
	 D1.KeyField1,                                                                                                
	 D1.KeyField2,      
	 
	 Replace(D1.KeyField3,'Open','Closed') as KeyField3,
	                                                
	 D1.Field1,                     -- ADD/CORRECT				(Field1)   
	 D1.Field2,						-- EMPLOYEE ID				(Field2)             
	 D1.Field3,                     -- EMPLOYEE LAST			(Field3)     
	 D1.Field4,						-- EMPLOYEE FIRST			(Field4)
	 D1.Field5,                     -- WORK STATE				(Field5)                                         
	 D1.Field6,                     -- LEAVE_ID					(Field6)                                                                                                
	 D1.Field7,                     -- LEAVE_TYPE				(Field7)                                                                    
	 D1.Field8,						-- LEAVE OF ABSENCE TYPE	(Field8)                                         
	 D1.Field9,                     -- FIRST DAY OF LEAVE		(Field9)                                                                                                
	 D1.Field10,                    -- LESTIMATED LAST DATE OF LEAVE (Field10)                
	 D1.Field11,					-- LAST DAY WORKED			(Field11)  
	 D1.Field12,					-- CONFIRMED RTW DATE		(Field12)    
	 'Open',                        -- STATUS					(Field13)            
	 D1.Field14,                    -- REDUCED HOURS			(Field14) 
	 D1.Field15,                     -- WORK RELATED INDICATOR   (Field15)   
	 '001',
	 'Create Closed Records for Open(with a Confirmed Return to Work Date)'
	  , D1.Field61	
From DataIOGenericFMLA D1 
	
	Left JOIN ArchiveDataIOGenericFMLA D2
		On D1.mapJobID = D2.mapJobID
		And D1.KeyField1 = D2.KeyField1
		AND D1.KeyField2 = D2.KeyField2
		and D2.KeyField3 Like '%Closed%'
		 
   Where D1.mapJobID = @intJobID    
    And D1.mapRecordType = 'D'         
	And D1.mapDirectionFlag = 0                                                                                      
	And D1.mapErrorCode Is Null                                                            
	and D1.KeyField3 Like '%Open%'
	and isnull(D1.Field12,'') <> ''  

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************                                      
#002. Create Open Records for all Closed              --  (with a Confirmed Return to Work Date)
Notes: Used for reporting corrections                                                                                    
*************************************************************************/ 
Set  @varLogMsg = 'Create Open Records for Closed(with no Open)' 

INSERT INTO DataIOGenericFMLA (                        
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
 Field1,                        -- ADD/CORRECT  (Field1)   
 Field2,						-- EMPLOYEE ID   (Field2)             
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,						-- EMPLOYEE FIRST   (Field4)
 Field5,                        -- WORK STATE    (Field5)                  
 Field6,  -- LEAVE_ID     (Field6)                                                                          
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                    
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)    
 Field9,				        -- FIRST DAY OF LEAVE   (Field9)                                                                                                
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                
 Field11,						-- LAST DAY WORKED   (Field11)  
 Field12,						-- CONFIRMED RTW DATE    (Field12)    
 Field13,                       -- STATUS     (Field13)            
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field40,
 Field50,
 Field61
 )
 SELECT DISTINCT
	 D1.mapJobID,         
	 D1.mapJobRunLogID,                                         
	 D1.mapDirectionFlag,                                  
	 D1.mapSystemID,                                                                                        
	 D1.mapClientID,                                                                                               
	 D1.mapRecordType,         
	 D1.mapActionCode,                                
	 D1.mapErrorCode,                                       
	 D1.KeyField1,                                              
	 D1.KeyField2,    
	 
	 Replace(D1.KeyField3,'Closed','Open') as KeyField3,
	                                                            
	 D1.Field1,                     -- ADD/CORRECT  (Field1)   
	 D1.Field2,						-- EMPLOYEE ID   (Field2)             
	 D1.Field3,                     -- EMPLOYEE LAST (Field3)     
	 D1.Field4,						-- EMPLOYEE FIRST   (Field4)
	 D1.Field5,                     -- WORK STATE    (Field5)                                         
	 D1.Field6,                     -- LEAVE_ID     (Field6)                                                                                       
	 D1.Field7,                     -- LEAVE_TYPE   (Field7)                                                                    
	 D1.Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)                                         
	 D1.Field9,                     -- FIRST DAY OF LEAVE   (Field9)                                                                                                
	 D1.Field10,                    -- LESTIMATED LAST DATE OF LEAVE (Field10)                
	 D1.Field11,					-- LAST DAY WORKED   (Field11)  
	 Null,							-- CONFIRMED RTW DATE    (Field12)    
	 'Closed',                      -- STATUS     (Field13)            
	 D1.Field14,                    -- REDUCED HOURS   (Field14) 
	 D1.Field15,       -- WORK RELATED INDICATOR   (Field15)  
	 '002',
	 'Create Open Records for all Closed (with a Confirmed Return to Work Date)'
	 ,D1.Field61
From DataIOGenericFMLA D1 
			 
   Where D1.mapJobID = @intJobID    
   And D1.mapRecordType = 'D'                                             
	And D1.mapDirectionFlag = 0                                                                                      
	And D1.mapErrorCode Is Null                     
	and D1.KeyField3 Like '%Closed%'
	-- and isnull(D1.Field12,'') <> '' 
	and isNull(D1.Field40,'') Not in ('001')

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/*************************************************************************         
#003. Create Open Records for Closed(with no Confirmed Return to Work Date).                        
Notes:                                                     
*************************************************************************/ 
Set  @varLogMsg = 'Create Open Records for Closed(with no Confirmed Return to Work Date)' 

Select KeyField1, KeyField2, KeyField3, mapActionCode, CONVERT(VARCHAR(10), Cast(Field9 AS DATE), 112) as BeginDate, CONVERT(VARCHAR(10), Cast(Field10 AS DATE), 112) as EndDate, Field12,
	ROW_NUMBER() OVER(PARTITION BY KeyField1 ORDER BY  CONVERT(VARCHAR(10), Cast(Field9 AS DATE), 112) Desc) AS RowNumber
into #TempLastReported
From DataIOGenericFMLA 
Where mapJobID = @intJobID    
    And mapRecordType = 'D'                                             
	And mapDirectionFlag = 0 
	And mapErrorCode Is Null                                                            
	and isNull(Field40,'') Not in ('001','002')


INSERT INTO DataIOGenericFMLA (                        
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
 Field1,                        -- ADD/CORRECT  (Field1)   
 Field2,						-- EMPLOYEE ID   (Field2)             
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,						-- EMPLOYEE FIRST   (Field4)
 Field5,                        -- WORK STATE    (Field5)                                         
 Field6,                        -- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                    
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)    
 Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                                                  
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                
 Field11,						-- LAST DAY WORKED   (Field11)  
 Field12,						-- CONFIRMED RTW DATE    (Field12)    
 Field13,                       -- STATUS     (Field13)            
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field40,
 Field50,
 Field61
 )

SELECT DISTINCT
	 D1.mapJobID,         
	 D1.mapJobRunLogID,                                         
	 D1.mapDirectionFlag,                                  
	 D1.mapSystemID,                                   
	 D1.mapClientID,                
	 D1.mapRecordType,         
	 D1.mapActionCode,                               
	 D1.mapErrorCode,                                       
	 D1.KeyField1,                                                                                                
	 'USA-Administrative Leave',                  
	 
	 Replace(D1.KeyField3,'Closed','Open') as KeyField3,
	                                              
	 D1.Field1,		                -- ADD/CORRECT				(Field1)   
	 D1.Field2,						-- EMPLOYEE ID				(Field2)             
	 D1.Field3,                     -- EMPLOYEE LAST			(Field3)     
	 D1.Field4,						-- EMPLOYEE FIRST			(Field4)
	 D1.Field5,                     -- WORK STATE				(Field5)                                         
	 D1.Field6,                     -- LEAVE_ID					(Field6)                                                                                                
	 D1.Field7,							-- LEAVE_TYPE				(Field7)                                                                    
	 'USA-Administrative Leave',	-- LEAVE OF ABSENCE TYPE	(Field8)    
                                     
	 Convert(VarChar(10),Cast(Dateadd(dd,1,D1.Field10) AS DATETIME),101) as Field9 ,                     -- FIRST DAY OF LEAVE		(Field9)                             
	 Convert(VarChar(10),Cast(Dateadd(dd,1,D1.Field10) AS DATETIME),101) as Field10,                    -- LESTIMATED LAST DATE OF LEAVE (Field10)      
	 D1.Field11,					-- LAST DAY WORKED			(Field11)  
	 D1.Field12,					-- CONFIRMED RTW DATE		(Field12)    
	 'Closed',                      -- STATUS					(Field13)            
	 D1.Field14,                    -- REDUCED HOURS			(Field14) 
	 D1.Field15,                     -- WORK RELATED INDICATOR   (Field15)   
	 '003',
	 'Create Open Records for Closed(with no Confirmed Return to Work Date)'
	 ,D1.Field61
From DataIOGenericFMLA D1 
	
	JOIN #TempLastReported T On 
		T.KeyField1	= D1.KeyField1 and 
		T.KeyField2	= D1.KeyField2 and 
		T.KeyField3 = D1.KeyField3 and 
		T.RowNumber = 1 
		and T.KeyField3 Like '%Closed%'
		and isnull(T.Field12,'') = ''  

	Left JOIN ArchiveDataIOGenericFMLA D2
		On D1.mapJobID = D2.mapJobID
		And D1.KeyField1 = D2.KeyField1
		And D1.KeyField2 = D2.KeyField2
		And D2.KeyField3 Like '%Closed%'
		 
	Left Join #STD_MAXED STD
		On STD.mapJobID = D1.mapJobID 
		And STD.EventId = D1.KeyField1
		 
	Left Join #LTD_Pending LTD
		On STD.mapJobID = LTD.mapJobID
		And STD.SubscriberID = LTD.SubscriberID 

   Where D1.mapJobID = @intJobID    
    And D1.mapRecordType = 'D'                                             
	And D1.mapDirectionFlag = 0                                                                                      
	And D1.mapErrorCode Is Null                                                            
	And D1.KeyField3 Like '%Closed%'
	And isnull(D1.Field12,'') = ''  
	And isNull(D1.Field40,'') Not in ('001','002')
	and (STD.EventId is Null and LTD.SubscriberID is Null)
	and D1.Field61 not Like 'Pregnancy%Related'
	--and D1.Field61 not Like 'Newborn%Mother'
		       
Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                      
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg  

/***************************************************
Get Main Output (LTD)
Notes 
When the LTD claim is approved and the Benefit Begin date (EP or USR EP +1) is equal to or less than the run date of the file, 
Send Leave of Absence Type USA-Long Term Disability 
***************************************************/
Set @varLogMsg = 'Get Main Output (LTD)'  

INSERT INTO DataIOGenericFMLA (                           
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
 Field1,                        -- ADD/CORRECT  (Field1)                      
 Field2,                        -- EMPLOYEE ID   (Field2)                                                            
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,                        -- EMPLOYEE FIRST   (Field4)            
 Field5,						-- WORK_STATE    (Field5)                                                         
 Field6,                        -- LEAVE_ID     (Field6)    
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                         
 Field8,                        -- LEAVE OF ABSENCE TYPE  (Field8)                                         
 Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                         
 Field10,						-- LESTIMATED LAST DATE OF LEAVE (Field10)                                          
 Field11,                       -- LAST DAY WORKED   (Field11)                   
 Field12,						-- CONFIRMED RTW DATE    (Field12)         
 Field13,                       -- STATUS     (Field13)        
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15                       -- WORK RELATED INDICATOR   (Field15)         
 )

 Select Distinct
	@intJobID,														-- mapJobID           
	@intJobRunLogID,												-- mapJobRunLogID 
	0,																-- mapDirectionFlag                  
	@intSystemID,													-- mapSystemID                     
	@intClientID,													-- mapClientID                    
	'D',															-- mapRecordType        
	NULL,															-- mapActionCode                          
	NULL,															-- mapErrorCode   

	T.KeyField1														as Keyfield1,
	'USA-Long Term Disability'										as KeyField2,
	'1-Open'														as KeyField3,

	Null,																	-- ADD/CORRECT  (Field1)   
	EI.EmployeeID,															-- EMPLOYEE ID   (Field2) 
	EI.LastName,															-- EMPLOYEE LAST (Field3)  
	EI.FirstName,															-- EMPLOYEE FIRST   (Field4)    
	EI.WorkLocationJurisdictionCode,										-- WORK_STATE    (Field5)   
	T.LTD_ClaimId,															-- LEAVE_ID     (Field6) 												

	'C'		as PeriodTypeCode,												-- LEAVE_TYPE   (Field7) 
	 
	Replace(T.REF,'Short','Long')											as REF, 
	Convert(VarChar(10),Dateadd(day,1, cast(T.ESTIMATED_LAST_DATE_OF_LEAVE as Date)),101)			as FIRST_DAY_OF_LEAVE,
	Convert(VarChar(10),Dateadd(day,7, cast(T.ESTIMATED_LAST_DATE_OF_LEAVE  as Date)),101)			as ESTIMATED_LAST_DATE_OF_LEAVE,

	Null	as LAST_DAY_WORKED,												-- LAST DAY WORKED				(Field11)  
	Null	as CONFIRMED_RTW_DATE,											-- CONFIRMED RTW DATE			(Field12)
	'Open' as Status,														-- STATUS						(Field13)
	Null	as REDUCED_HOURS,												-- REDUCED HOURS				(Field14)
	'N'	-- T.WORK_RELATED_INDICATOR											-- WORK RELATED INDICATOR   	(Field15)  

From #T4 T

	JOIN #TempLastReported T2 On 
		T.KeyField1	= T2.KeyField1 and 
		T.KeyField2	= T2.KeyField2 and 
		T.KeyField3 = T2.KeyField3 and 
		T2.RowNumber = 1 
		and T2.KeyField2 Like '%Short Term%'
		and T2.KeyField3 Like '%Closed%'
		and T.LTD_ClaimId is not null 

Left Join #ReducedHours RH
	ON RH.EventID = T.EventID  
	And RH.PeriodID = T.PeriodID 

Join #EmployeeInfo EI
	ON EI.EventID = T.EventID 
	and EI.RowNumber = 1



Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg


/*************************************************************************         
#004. Create Open Records for USA-Administrative Leave.                        
Notes:  
		If the STD is exhausted and there are not other approved leave periods 
		and the last Leave Absence Type sent was USA-Short Term Disability 
		and the LTD claim is still pending 
		Then send an ADD (A) row with a Leave Absence Type of USA-Administrative Leave                                           
*************************************************************************/ 
Set  @varLogMsg = 'Create Open Records for Closed(with no Confirmed Return to Work Date)' 

INSERT INTO DataIOGenericFMLA (                        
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
 Field1,                 -- ADD/CORRECT  (Field1)   
 Field2,						-- EMPLOYEE ID   (Field2)             
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,						-- EMPLOYEE FIRST   (Field4)
 Field5,                        -- WORK STATE    (Field5)                                         
 Field6,                        -- LEAVE_ID     (Field6)                                                                                                
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                    
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)    
 Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                                                  
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                
 Field11,						-- LAST DAY WORKED   (Field11)  
 Field12,						-- CONFIRMED RTW DATE    (Field12)    
 Field13,                       -- STATUS     (Field13)            
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field40,
 Field50
 )

SELECT DISTINCT
	 D1.mapJobID,         
	 D1.mapJobRunLogID,                                         
	 D1.mapDirectionFlag,                                  
	 D1.mapSystemID,                                   
	 D1.mapClientID,                                                                                               
	 D1.mapRecordType,         
	 D1.mapActionCode,                                 
	 D1.mapErrorCode,                                       
	 D1.KeyField1,                        
	 'USA-Administrative Leave',                  
	 
	 Replace(D1.KeyField3,'Closed','Open') as KeyField3,
	                                              
	 D1.Field1,		                -- ADD/CORRECT				(Field1)   
	 D1.Field2,						-- EMPLOYEE ID				(Field2)             
	 D1.Field3,                     -- EMPLOYEE LAST			(Field3)     
	 D1.Field4,						-- EMPLOYEE FIRST			(Field4)
	 D1.Field5,                     -- WORK STATE				(Field5)                                         
	 D1.Field6,						-- LEAVE_ID					(Field6)                                                                                                
	 'C',							-- LEAVE_TYPE				(Field7)                                                                    
	 'USA-Administrative Leave',						-- LEAVE OF ABSENCE TYPE	(Field8)    
                     
	 Convert(VarChar(10),Cast(Dateadd(dd,1,D1.Field10) AS DATETIME),101) as Field9 ,                -- FIRST DAY OF LEAVE		(Field9)                             
	 Convert(VarChar(10),Cast(Dateadd(dd,6,D1.Field10) AS DATETIME),101) as Field10,                -- LESTIMATED LAST DATE OF LEAVE (Field10)      
	 D1.Field11,					-- LAST DAY WORKED			(Field11)  
	 D1.Field12,					-- CONFIRMED RTW DATE		(Field12)    
	 'Closed',                      -- STATUS					(Field13)            
	 D1.Field14,                    -- REDUCED HOURS			(Field14) 
	 D1.Field15,                     -- WORK RELATED INDICATOR   (Field15)   
	 '004',
	 'Create Open Records for USA-Administrative Leave'

From DataIOGenericFMLA D1 
	
	JOIN #TempLastReported T On 
		T.KeyField1	= D1.KeyField1 and 
		T.KeyField2	= D1.KeyField2 and 
		T.KeyField3 = D1.KeyField3 and 
		T.RowNumber = 1 
		and T.KeyField3 Like '%Closed%'

	Left JOIN ArchiveDataIOGenericFMLA D2
		On D1.mapJobID = D2.mapJobID
		And D1.KeyField1 = D2.KeyField1
		And D1.KeyField2 = D2.KeyField2
		And D2.KeyField3 Like '%Closed%'
		 
	Left Join #STD_MAXED STD
		On STD.mapJobID = D1.mapJobID 
		And STD.EventId = D1.KeyField1
		 
	Left Join #LTD_Pending LTD
		On STD.mapJobID = LTD.mapJobID
		And STD.SubscriberID = LTD.SubscriberID 

   Where D1.mapJobID = @intJobID    
    And D1.mapRecordType = 'D'                                             
	And D1.mapDirectionFlag = 0                                                                                      
	And D1.mapErrorCode Is Null                                                            
	And D1.KeyField3 Like '%Closed%'
	And isnull(D1.Field12,'') = ''  
	And isNull(D1.Field40,'') Not in ('001','002')
	and STD.EventId is not Null 
	and LTD.SubscriberID is not Null

Drop Table #TempLastReported

/*************************************************************************         
#005. Create Open Records for USA-Administrative Leave.                        
Notes:  
	  If the leave was pending in Navilink and then is Denied and closed without any leave period being approved, 
	  we need to track the pending internally for this tracking as 
	  we then need to send an ADD (A) row for Leave of Absence type of USA-Administrative leave 
	  with the leave begin date and end date would be equal to the begin date of the earliest denied period for the closed leave event.                                     
*************************************************************************/ 
Set  @varLogMsg = 'Create Open Records for USA-Administrative Leave(Denied and closed without being approved)' 

Select Ev.EventID, Lv.CurrentStatus
into #LV_APPROVED
	FROM DataIOFMLEvent Ev    

	JOIN DataIOFMLLeave Lv           
	ON Lv.mapJobID = Ev.mapJobID                                                                   
	AND Lv.EventID = Ev.EventID  
 
where 
	Ev.MapJobID = @intJobID 
	and Lv.CurrentStatus = 'APPROVED'

INSERT INTO DataIOGenericFMLA (                        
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
 Field1,                 -- ADD/CORRECT  (Field1)   
 Field2,						-- EMPLOYEE ID   (Field2)   
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,						-- EMPLOYEE FIRST   (Field4)
 Field5,                        -- WORK STATE    (Field5)                                         
 Field6,                   -- LEAVE_ID     (Field6)                                                                          
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                    
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)    
 Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                                                  
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                
 Field11,						-- LAST DAY WORKED   (Field11)  
 Field12,						-- CONFIRMED RTW DATE    (Field12)    
 Field13,                       -- STATUS     (Field13)            
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field40,
 Field50
 )

 Select  
	
	@intJobID,														-- mapJobID           
	@intJobRunLogID,												-- mapJobRunLogID 
	0,																-- mapDirectionFlag                  
	@intSystemID,													-- mapSystemID                     
	@intClientID,													-- mapClientID                    
	'D',															-- mapRecordType      
	NULL,															-- mapActionCode                          
	NULL,															-- mapErrorCode  

	Ev.EventID																	as KeyField1 
	,'USA-Administrative Leave'													as KeyField2
	,Cast(Min(Lv.PeriodID) as Varchar) + '-' + EV.OpenLeaveIndicatorCode		as KeyField3
	
	,Null																		-- ADD/CORRECT  (Field1)  
	,Rtrim(isnull(EI.EmployeeID,'')) as EmployeeID								-- EMPLOYEE ID   (Field2) 
	,EI.LastName																-- EMPLOYEE LAST (Field3)  
	,EI.FirstName																-- EMPLOYEE FIRST   (Field4)   
	,EI.WorkLocationJurisdictionCode											-- WORK_STATE    (Field5)   

	,Ev.EventID																	-- LEAVE_ID     (Field6)

	,Case 
		when Lv.PeriodTypeCode = 'FULL'	Then 'C'
		when Lv.PeriodTypeCode = 'INT'	Then 'I'    
		when Lv.PeriodTypeCode = 'RED'	Then 'R' 
	Else Lv.PeriodTypeCode End as PeriodTypeCode								-- LEAVE_TYPE   (Field7) 

	,'USA-Administrative Leave'													-- LEAVE OF ABSENCE TYPE  (Field8) 

	,Convert(VarChar(10),Min(Cast(LV.BeginDate AS DATETIME)),101)		AS FIRST_DAY_OF_LEAVE	
	,Convert(VarChar(10),Min(Cast(LV.BeginDate AS DATETIME)),101)		AS ESTIMATED_LAST_DATE_OF_LEAVE	
	,Convert(VarChar(10),Min(Cast(EV.LastWorkDate AS DATETIME)),101)	AS LAST_DAY_WORKED
	 ,CASE 
		WHEN EV.RTWDateTypeCode = 'C'
		THEN Convert(VarChar(10),Min(Cast(EV.RTWDate AS DATETIME)),101)	                                                                 
		END															AS CONFIRMED_RTW_DATE
	,Case 
		When EV.OpenLeaveIndicatorCode = 'O' then 'Open'
		When EV.OpenLeaveIndicatorCode = 'C' then 'Closed'
		Else EV.OpenLeaveIndicatorCode End as OpenLeaveIndicatorCode
	
	,Null
	,'N'
	,'005'
	,'Denied and closed without being approved'

	FROM DataIOFMLEvent Ev    

	JOIN DataIOFMLLeave Lv           
	ON Lv.mapJobID = Ev.mapJobID                                                                   
	AND Lv.EventID = Ev.EventID  
 
	Left Join DataIOFMLRefReasonForLeave RSN
	On	RSN.ID = Ev.ReasonForLeaveID
	And	RSN.mapJobID = Ev.mapJobId

	Join #EmployeeInfo EI
	ON EI.EventID = Ev.EventID 

where 
	Ev.MapJobID = @intJobID 
    and Lv.CurrentStatus = 'DENIED' 
	and Lv.PeriodTypeCode = 'FULL'	
	and EV.OpenLeaveIndicatorCode = 'C'
	AND RSN.ShortDescription <> 'ADA'
	-- AND EV.LastWorkDate is not null 
	and Ev.EventID Not in (Select EventID From #LV_APPROVED)
--	and  Ev.EventID >= '15303223'
-- Lv.CurrentStatus
 
--OpenLeaveIndicatorCode
--Closed
Group by Ev.EventID, EV.OpenLeaveIndicatorCode

	,EI.EmployeeID
	,EI.TaxPayerID
	,EI.LastName
	,EI.FirstName
	,EI.WorkLocationJurisdictionCode
	,Lv.PeriodTypeCode 
	,EV.RTWDateTypeCode

Order by Min(Cast(LV.BeginDate AS DATETIME)) DESC

Drop taBLE #LV_APPROVED

/********************************************************************************************************
Rule: #006
     If we have sent a row on the file and then the leave event (all periods) is cancelled, 
     send an A row on the file with a confirmed RTW date equal to the earliest begin date of the leave that had been sent
*********************************************************************************************************/

Set @varLogMsg = 'Identify Cancelled Leaves' 

/**************************
Identify Cancelled Leaves
***************************/
/* Checking against the archive */
Select Distinct KeyField1,	KeyField2,	KeyField3,	Field1,	Field2,	Field3,	Field4,	Field5,	Field6,	Field7,	
		Field8, Field9,	Field10,	Field11,	Field12,	Field13,	Field14,	Field15, Field61, Null as MapErrorCode
Into #Tmp_Cancelled
from ArchiveDataIOGenericFMLAHistory A
where A.MapJobID = @intJobID
and A.Keyfield1 in (
                /* Identify Cancelled */
                Select Cast(Ev.EventID as Varchar)
                From DataIOFMLEvent Ev
                Left Join DataIOFMLLEave Lv
                                On          Lv.mapJobId = Ev.mapJobId
                                And        Lv.EventId = Ev.EventId
                                And Lv.CurrentStatus Not Like 'Cancelled%' 
                Where Ev.mapjobid = @intJobID
                And Lv.EventId Is Null 
)
and        A.mapActionCode is not Null
and        A.mapErrorCode is Null
and (A.Field31+A.Field32+A.Field33+A.Field34)>0
and isNull(A.Field50,'') <> 'Cancelled without being closed' 

/**************************
Remove Administrative Leaves
***************************/
Select KeyField1, Max(Cast(Field9 as Date)) as Field9 
Into #AdminLeaveSent 
From #Tmp_Cancelled
Where Field8 = 'USA-Administrative Leave'
Group by KeyField1

Update  C
Set MapErrorCode = 99 
from #Tmp_Cancelled C
Join #AdminLeaveSent AL
On C.KeyField1 = AL.KeyField1
and Cast(C.Field9 as Date) <=  Cast(AL.Field9 as Date)

/**************************
Remove Closed Leaves
***************************/
Select KeyField1, Max(Cast(Field9 as Date)) as Field9
Into #CloseLeaveSent 
From #Tmp_Cancelled
Where Field13 = 'Closed'
and MapErrorCode is null
Group by KeyField1

Update  C
Set MapErrorCode = 98 
from #Tmp_Cancelled C
Join #CloseLeaveSent AL
On C.KeyField1 = AL.KeyField1
and Cast(C.Field9 as Date) <= Cast(AL.Field9 as Date)

/**************************
Get Results 
***************************/
INSERT INTO DataIOGenericFMLA (                        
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
 Field1,                 -- ADD/CORRECT  (Field1)   
 Field2,						-- EMPLOYEE ID   (Field2)   
 Field3,                        -- EMPLOYEE LAST (Field3)     
 Field4,						-- EMPLOYEE FIRST   (Field4)
 Field5,                        -- WORK STATE    (Field5)                                         
 Field6,                   -- LEAVE_ID     (Field6)                                                                          
 Field7,                        -- LEAVE_TYPE   (Field7)                                                                    
 Field8,						-- LEAVE OF ABSENCE TYPE  (Field8)    
 Field9,						-- FIRST DAY OF LEAVE   (Field9)                                                                                  
 Field10,                       -- LESTIMATED LAST DATE OF LEAVE (Field10)                
 Field11,						-- LAST DAY WORKED   (Field11)  
 Field12,						-- CONFIRMED RTW DATE    (Field12)    
 Field13,                       -- STATUS     (Field13)            
 Field14,                       -- REDUCED HOURS   (Field14) 
 Field15,                       -- WORK RELATED INDICATOR   (Field15)   
 Field40,
 Field50
 )

Select 
	@intJobID,														-- mapJobID           
	@intJobRunLogID,												-- mapJobRunLogID 
	0,																-- mapDirectionFlag   
	@intSystemID,													-- mapSystemID                     
	@intClientID,													-- mapClientID                    
	'D',															-- mapRecordType        
	NULL,															-- mapActionCode                          
	NULL,															-- mapErrorCode  

	KeyField1, KeyField2, Replace(KeyField3,'Open','Closed'), Field1, Field2, Field3,	Field4,	Field5,	
	Field6, Field7,	Field8, Field9,	Field10,	Field11,	Field9,	'Closed',	Field14,	Field15, '006'
	,'Cancelled without being closed' 

From #Tmp_Cancelled
Where MapErrorCode is null

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                          
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 

Drop table #Tmp_Cancelled
Drop table #AdminLeaveSent
Drop table #CloseLeaveSent

/**************************************************************************/


/*************************************************************************                        
11.For a delivering mom leave that moves from Pregnancy to Newborn mother, do not send a closed row for the pregnancy leave: internal to UNUM note.  
When the leave moves from Pregnancy to Newborn mother it is likely that the Leave Absence type would change for Workday, 
so we would send an ADD (A) row for the new Leave Absence type                                                                               
*************************************************************************/  
Set  @varLogMsg = 'Error out Pregnancy Related with no RTW'  

Update D                   
	Set mapErrorCode = '91',                                                                                      
    Field40 = 91,                                                                     
    Field50 = @varLogMsg    
From DataIOGenericFMLA D  
Where D.mapJobID = @intJobID 
	And D.mapRecordType = 'D'                                             
	And D.mapDirectionFlag = 0                                                                                      
	And D.mapErrorCode Is Null   
	
	And isnull(D.Field12,'') = '' 
	And D.KeyField3 Like '%Closed%'
	and D.Field61  Like '%Pregnancy%Related%'

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                          
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/*************************************************************************                                      
#2. Error out Future Events.                         
Notes: No future dates will be sent.  The begin date of the leave will be sent when it is equal              
to or less than the reporting date.                                                                                    
*************************************************************************/   
Set  @varLogMsg = 'Error out Future Events'  

Update D                   
	Set mapErrorCode = '90',                                
    Field40 = 90,         
    Field50 = @varLogMsg    
From DataIOGenericFMLA D                                                                   
Where D.mapJobID = @intJobID                                
And (
	ISNULL(CAST (Field9  AS DATE),@dteRunDate)  > @dteRunDate OR 
	ISNULL(CAST (Field11  AS DATE),@dteRunDate) > @dteRunDate OR 
	ISNULL(CAST (Field12 AS DATE),@dteRunDate)  > @dteRunDate
	)
And D.mapRecordType = 'D'                                             
And D.mapDirectionFlag = 0                                                                                      
And D.mapErrorCode Is Null                                                            

Set  @varLogMsg = @varLogMsg + ' - ' + Convert (VarChar, @@RowCount)                                   
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   

/**************************************************************************************************************
**************************************************************************************************************/
 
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

go
dba.stagetodbo
go
