CREATE PROCEDURE stage.sp_TCS_JobLogic_NYLife_Lifecare_FMLA_PushReport
 (
  @intClientID    as int,
  @intJobID      as int,
  @intSystemID  as int,
  @intJobRunLogID  as int,
  @intTestMode    as int,
  @intAuditMode    as int,
  @intTrackChanges as int
 )
 As Begin

/******************************************************************
Purpose :
Returns : None
Authors : Seamus Cunningham 04/04/2017
Reviewer:
History :
Notes :
*******************************************************************/
DECLARE @varStoredProc varchar(200)
DECLARE @varLogMsg  varchar(500)
DECLARE @vcRegValue  varchar(255)
DECLARE @varSPName  varchar(200)
DECLARE @varMessage  varchar(200)
DECLARE @dteCurrentDate VARCHAR(10)
DECLARE @dteRunDate DATETIME

DECLARE @dteReportBeginDate DATETIME
DECLARE @dteReportEndDate DATETIME
/*
 DECLARE @intClientID  int
 DECLARE @intJobID   int
 DECLARE @intJobRunLogID int
 DECLARE @intTestMode  int
 DECLARE @intAuditMode  int
 DECLARE @intTrackChanges int
SET  @intClientID  = 22034
SET  @intJobID   = 5078
SET  @intJobRunLogID = -1
SET  @intTestMode  = 0
SET  @intAuditMode  = 0
SET  @intTrackChanges = 1
*/

SET @varSPName = OBJECT_NAME(@@PROCID)

BEGIN TRY
/******************************************************************
  Set Run Date
*******************************************************************/
SET @varLogMsg = 'Set Run Date'

EXEC sp_mapGetDBRegValue @intClientID,
       @intJobID,
       'JobRunDate',
       @vcRegValue OUTPUT

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)
BEGIN
 SET @dteRunDate = convert(datetime,convert(varchar(10),GetDate(),101))
END
ELSE
BEGIN
 SET @dteRunDate= CONVERT(datetime, @vcRegValue)
END

SET @vcRegValue = NULL
SET @dteCurrentDate = CONVERT(varchar(10), @dteRunDate, 10)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Set Report Begin and End Dates
*******************************************************************/
SET @varLogMsg = 'Set Report Begin and End Dates: '

--start of last week
set @dteReportBeginDate = (
SELECT DATEADD(wk, DATEDIFF(wk, 6,
CASE DATEPART(dw,@dteRunDate)
WHEN 1 THEN DATEADD(d,-1,@dteRunDate)
ELSE @dteRunDate
END
), 0)
)

--end of last week
set @dteReportEndDate = (
SELECT DATEADD(wk, DATEDIFF(wk, 6,
CASE DATEPART(dw,@dteRunDate)
WHEN 1 THEN DATEADD(d,-1,@dteRunDate)
ELSE @dteRunDate
END
), 6)
)

SET @varLogMsg = @varLogMsg + CONVERT(varchar(10), @dteReportBeginDate, 10) + ', ' + CONVERT(varchar(10), @dteReportEndDate, 10)
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
 Detail Record Mapping - Build Approved Leave List
*******************************************************************/

SET @varLogMsg = 'Build Approved Leave List'

Select Distinct
Lv.EventID,
Lv.PeriodID,
Min(Lv.PeriodTypeCode) as PeriodTypeCode,
 isnull(
 SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
  When 'APPROVED-NON COUNT' Then '5Approved'
  When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription
  When 'Cancelled-Error' Then '1Cancelled'
  Else '4Pending' End),6,25) 
  , Lv.CurrentStatus  )As LeaveStatus,

Lv.BeginDate,
Lv.EndDate,
DATEADD(d,-1,@dteReportBeginDate) as ChangeDate
Into #TmpLeaveStatus

From DataIOFMLLeave Lv

Left Join DataIOFMLLeaveProtectionStatus LPPS
	On Lv.mapJobId = LPPS.mapJobId
	And Lv.EventID  = LPPS.EventID
	And Lv.PeriodID = LPPS.PeriodID

where  Lv.mapJobId =  @intJobID
and isNull(LPPS.ProtectionStatusDescription,'') <> 'Cancelled-Error'

Group By
 Lv.EventID,
 Lv.PeriodID,
 Lv.BeginDate,
 Lv.EndDate,
 Lv.CurrentStatus

--Select Distinct
-- LPPS.EventID,
-- LPPS.PeriodID,
-- Min(L.PeriodTypeCode) as PeriodTypeCode,
-- SubString (Max (Right ('0000' + Cast (LPPS.PeriodID As VarChar(3)),4) + Case LPPS.ProtectionStatusDescription
--  When 'Approved' Then '6'+LPPS.ProtectionStatusDescription
--  When 'APPROVED-NON COUNT' Then '5Approved'
--  When 'Pending' Then '4'+LPPS.ProtectionStatusDescription
--  When 'Cancelled' Then '3'+LPPS.ProtectionStatusDescription
--  When 'Denied' Then '2'+LPPS.ProtectionStatusDescription
--  When 'Cancelled-Error' Then '1Cancelled'
--  Else '4Pending' End),6,25) As LeaveStatus,
-- L.BeginDate,
-- L.EndDate,
-- 0 As CurrentLeave,
-- 0 As EarliestLeave,
-- 0 As EarliestReduced,
-- DATEADD(d,-1,@dteReportBeginDate) as ChangeDate
--Into #TmpLeaveStatus
--From DataIOFMLLeaveProtectionStatus LPPS
-- Inner Join DataIOFMLLeave L
--  On L.mapJobId = LPPS.mapJobId
--  And L.EventID  = LPPS.EventID
--  And L.PeriodID = LPPS.PeriodID
--  And L.mapErrorCode Is Null
--Where LPPS.mapJobID = @intJobID
---- And ( LPPS.ProtectionStatusDescription Like '%Approved%')
---- And L.PeriodTypeCode in ('Full','RED')
--Group By
-- LPPS.EventID,
-- LPPS.PeriodID,
-- L.BeginDate,
-- L.EndDate

--Update #TmpLeaveStatus
--Set CurrentLeave = 1
--From #TmpLeaveStatus T
--Where T.EndDate = (Select max (T2.EndDate) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID)

--Update #TmpLeaveStatus
--Set EarliestLeave = 1
--From #TmpLeaveStatus T
--Where T.EndDate = (Select min (T2.EndDate) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID)

--Update #TmpLeaveStatus
--Set EarliestReduced = 1
--From #TmpLeaveStatus T
--Where T.PeriodID = (Select min (T2.PeriodId) From #TmpLeaveStatus T2 Where T2.EventID = T.EventID AND T2.PeriodTypeCode = 'RED')


CREATE NONCLUSTERED INDEX ix_TmpLeaveStatus_EventID
ON #TmpLeaveStatus ([EventID])


-- update change date for Period level change
Update #TmpLeaveStatus
Set ChangeDate = cast(FAH.EffectiveDate as Date)
From #TmpLeaveStatus T
Join DataIOFMLActionHistory FAH on FAH.mapJobID = @intJobID
and FAH.EventID = T.EventID
and FAH.PeriodID = T.PeriodID
and FAH.EffectiveDate >= @dteReportBeginDate
and FAH.EffectiveDate <= @dteReportEndDate

-- update change date for event level change
Update #TmpLeaveStatus
Set ChangeDate = cast(FAH.EffectiveDate as Date)
From #TmpLeaveStatus T
Join DataIOFMLActionHistory FAH on FAH.mapJobID = @intJobID
and FAH.EventID = T.EventID
and FAH.PeriodID is Null
and FAH.EffectiveDate >= @dteReportBeginDate
and FAH.EffectiveDate <= @dteReportEndDate

-- update change date for RTW Status change
Update #TmpLeaveStatus
Set ChangeDate = cast(E.UpdateDate as Date)
From #TmpLeaveStatus T
Join DataIOFMLEvent E on E.mapJobID = @intJobID
and E.EventID = T.EventID
and E.UpdateDate >= @dteReportBeginDate
and E.UpdateDate <= @dteReportEndDate
and RTWDate is not null
and RTWDateTypeCode in( 'C','V')

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/***************************************************
Create Report Reason Lookup Table
***************************************************/
SET @varLogMsg = 'Create Report Reason Lookup Table '

Declare @ReportReasonList Table (
 EventId Int,
 PeriodId Int,
 ReportReason VarChar(20),

 Priority Int)

Insert Into @ReportReasonList
Select Distinct
 AH.EventID,
 AH.PeriodID,
 RefReason.OCIReason,
 RefReason.Priority
From DataIOFMLActionHistory AH
Inner Join FMLOCIRefReportReason RefReason
 On AH.LeaveActionID = RefReason.FMLLeaveActionID
Where AH.mapJobID = @intJobID
 And AH.PeriodID Is Not Null

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/***************************************************
Create Status Reason Lookup Table
***************************************************/
SET @varLogMsg = 'Create Status Reason Lookup Table'

Declare @StatusReasonList Table (
	EventId Int,
	PeriodId Int,
	Status VarChar(80),
	Description VarChar(20))

Insert Into @StatusReasonList
Select Distinct
	LPPS.EventID,
	LPPS.PeriodID,
	Case LPPS.ProtectionStatusDescription
		When 'Approved' Then LPPS.ProtectionStatusDescription
		When 'APPROVED-NON COUNT' Then 'Approved'
		When 'Pending' Then LPPS.ProtectionStatusDescription
		When 'Cancelled' Then LPPS.ProtectionStatusDescription
		When 'Denied' Then LPPS.ProtectionStatusDescription
		When 'Cancelled-Error' Then 'Cancelled'
		Else 'Pending'
	End As LeaveStatus,
	PSR.ShortDescription
From DataIOFMLLeaveProtectionStatus LPPS
Inner Join DataIOFMLLeave L
	On	L.mapJobId = LPPS.mapJobId
	And L.EventID	 = LPPS.EventID
	And L.PeriodID = LPPS.PeriodID
	And L.mapErrorCode Is Null
Left Outer Join DataIOFMLRefProtectionStatusReason PSR
	On PSR.mapJobID = LPPS.mapJobId
	And PSR.ID = LPPS.ProtectionStatusReasonID
Where LPPS.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg
/***************************************************
Create Protections Lookup Table
***************************************************/
SET @varLogMsg = 'Create Protections Lookup Table '

Declare @ProtectionsList Table (
 EventId Int,
 PeriodId Int,
 Status VarChar(80),
 Description VarChar(20))

Insert Into @ProtectionsList
Select Distinct
 LPPS.EventID,
 LPPS.PeriodID,
 Case LPPS.ProtectionStatusDescription
  When 'Approved' Then LPPS.ProtectionStatusDescription
  When 'APPROVED-NON COUNT' Then 'Approved'
  When 'Pending' Then LPPS.ProtectionStatusDescription
  When 'Cancelled' Then LPPS.ProtectionStatusDescription
  When 'Denied' Then LPPS.ProtectionStatusDescription
  When 'Cancelled-Error' Then 'Cancelled'
  Else 'Pending'
 End As LeaveStatus,
 LPT.ShortDescription
From DataIOFMLLeaveProtectionStatus LPPS
Inner Join DataIOFMLLeave L
 On L.mapJobId = LPPS.mapJobId
 And L.EventID  = LPPS.EventID
 And L.PeriodID = LPPS.PeriodID
 And L.mapErrorCode Is Null

Left Outer Join DataIOFMLRefLeaveProtectionType LPT
 On LPT.mapJobID = LPPS.mapJobId
 And LPT.ProtectionTypeID = LPPS.ProtectionTypeID

Where LPPS.mapJobID = @intJobID
 And Case LPPS.ProtectionStatusDescription
  When 'Approved' Then LPPS.ProtectionStatusDescription
  When 'APPROVED-NON COUNT' Then 'Approved'
  When 'Pending' Then LPPS.ProtectionStatusDescription
  When 'Cancelled' Then LPPS.ProtectionStatusDescription
  When 'Denied' Then LPPS.ProtectionStatusDescription
  When 'Cancelled-Error' Then 'Cancelled'
  Else 'Pending'
 End In ('Approved','Pending')

 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
 EmployeeHomeNumber Record Mapping - TCS Data
*******************************************************************/
SET @varLogMsg = 'EmployeeHomeNumber Record Mapping - TCS Data'

Select Distinct IA.mapJobID, IA.EmployeeID,
--IA.AccessDetail AS EmployeeHomeNumber,
SUBSTRING (IA.AccessDetail ,1 , 3) + '-' + SUBSTRING (IA.AccessDetail ,4 , 3) + '-' + SUBSTRING (IA.AccessDetail ,7 , 4) AS  EmployeeHomeNumber
Into #TmpEmployeeHomeNumber
FROM tcsFMLAIndividualAccess IA
WHERE	IA.mapJobID = @intJobID
AND	IA.AccessTypeCode = 'HP'
AND	IA.IndividualCode = 'E'
And IA.AccessDetail != '9999999999'
Order by IA.EmployeeID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
 ManagersPhoneNumber Record Mapping - TCS Data
*******************************************************************/
SET @varLogMsg = 'ManagersPhoneNumber Record Mapping - TCS Data'

Select Distinct IA.mapJobID, IA.EmployeeID,
--IA.AccessDetail AS  ManagersPhoneNumber
SUBSTRING (IA.AccessDetail ,1 , 3) + '-' + SUBSTRING (IA.AccessDetail ,4 , 3) + '-' + SUBSTRING (IA.AccessDetail ,7 , 4) AS  ManagersPhoneNumber
Into #TmpManagersPhoneNumber
FROM tcsFMLAIndividualAccess IA
WHERE	IA.mapJobID = @intJobID
AND	IA.AccessTypeCode = 'BP'
AND	IA.IndividualCode = 'M'
And IA.AccessDetail != '9999999999'
Order by IA.EmployeeID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg


create table #StatusReasonStatusListFinal		                                                        
(
EventId INT,                                                                
PeriodId INT,                               
StuffedStatusReason VARCHAR(max)                                              

)
         
	insert into #StatusReasonStatusListFinal
	select EventID,
		PeriodID,
		 STUFF(              
		  (              
		  SELECT DISTINCT ( ',' + LST.Description)                        
		  FROM @StatusReasonList LST                                                                 
			Inner JOIN #TmpLeaveStatus TLS
				on TLS.EventID = LST.EventID
				and TLS.PeriodID = LST.PeriodID
		  WHERE LST.EventID= srl.EventID AND LST.PeriodId= srl.PeriodID                                                               
		  FOR XML PATH('')              
		  )              
		 ,1,1,'')                                                                         
	from @StatusReasonList srl
                       
		create index ix_StatusReasonListFinal_EventIDPeriodID on #StatusReasonStatusListFinal (EventID, PeriodID) include (StuffedStatusReason)

create table #ProtectionReasonListFinal		                                                        
(
EventId INT,                                                                
PeriodId INT,                               
StuffedProtection VARCHAR(max)                                              

)


	insert into #ProtectionReasonListFinal
	select EventID,
		PeriodID,
		 STUFF(              
		  (              
		  SELECT DISTINCT ( ',' + LST.Description)                        
		  FROM @ProtectionsList LST                                                                 
			Inner JOIN #TmpLeaveStatus TLS
				on TLS.EventID = LST.EventID
				and TLS.PeriodID = LST.PeriodID
		  WHERE LST.EventID= srl.EventID AND LST.PeriodId= srl.PeriodID                                                               
		  FOR XML PATH('')              
		  )              
		 ,1,1,'')                                                                         
	from @ProtectionsList srl
                       
		create index ix_ProtectionReasonListFinal_EventIDPeriodID on #ProtectionReasonListFinal (EventID, PeriodID) include (StuffedProtection)


/***************************************************
Create Records
***************************************************/
SET @varLogMsg = 'FMLA record Mapping'

INSERT INTO DataIOGenericFMLA
(
[mapJobID],
[mapJobRunLogID],
[mapDirectionFlag],
[mapSystemID],
[mapClientID],
[mapRecordType],
[KeyField1],
[KeyField2],
[KeyField3],
[Field1],
[Field2],
[Field3],
[Field4],
[Field5],
[Field6],
[Field7],
[Field8],
[Field9],
[Field10],
[Field11],
[Field12],
[Field13],
[Field14],
[Field15],
[Field16],
[Field17],
[Field18],
[Field19],
[field20],
[Field21],
[Field22],
[Field23],
[Field24],
[Field25],
[Field26],
[Field27],
[Field28],
[Field29],
[field30],
[Field31],
[Field70]
)
Select Distinct
	@intJobID,                                                            -- mapJobID
	@intJobRunLogID,                                                      -- mapJobRunLogID
	0,    -- mapDirectionFlag
	@intSystemID,                                                         -- mapSystemID
	@intClientID,                                                         -- mapClientID
	'DT',																  -- mapRecordType
	L.EventID,                                                            -- KeyField1
	L.PeriodId,                                                           -- KeyField2
	L.PeriodId,															  -- KeyField3
	Emp.LastName,																--( 1)  Last Name
	Emp.FirstName,																--( 2)  First Name
	isnull(RTRIM(Emp.EmployeeID),TCSDemo.EmployeeID), 							--( 3)  Employee ID
	Null,																		--( 4)
	RG.LongName,          														--( 5) Report Group
	Stuff(( Select ( ',' + RL.ReportReason)
   From @ReportReasonList RL
   Where RL.EventID= L.EventID
   And RL.PeriodId= L.PeriodID
   Order By RL.Priority
   For XML Path ('')) ,1,1,''),													--( 6) Report Reason
	convert(Varchar,convert(datetime, TLS.ChangeDate),101),						--( 7) Change Date
	convert(Varchar,L.EventID) + '-' + convert(Varchar,L.PeriodID),				--( 8) LEAVE Number
	Null,																		--( 9)
	convert(Varchar,convert(datetime,Ev.RequestDate),101),						--(10) Leave Requested Date
	RFL.ShortDescription,														--(11) Reason
	Case
		when L.PeriodTypeCode = 'Int'  then 'Intermittent'
		when L.PeriodTypeCode = 'Red'  then 'Reduced'
		when L.PeriodTypeCode = 'Full' then 'Full'
	Else L.PeriodTypeCode
	End as LeaveType,															--(12) Type
	Null,																		--(13)
	CL.LongDescription,															--(14) Classification
	convert(Varchar,convert(datetime,Ev.LastWorkDate),101),						--(15) Last Day Worked
	convert(Varchar,convert(datetime,L.BeginDate),101),							--(16) Leave Period Start Date

	case when (L.EndDate = '3000-12-31') then null else
		convert(Varchar,convert(datetime,L.EndDate),101)							
	end,																		--(17) Leave Period End Date

	convert(Varchar,convert(datetime,Ev.RTWDate),101),							--(18) Return to Work Date
	Case
	when Ev.RTWDateTypeCode = 'P' and Ev.RTWDate is Null Then ''
	when Ev.RTWDateTypeCode = 'P' and Ev.RTWDate is not Null Then 'Projected'
	when Ev.RTWDateTypeCode = 'V' Then 'Verified'
	when Ev.RTWDateTypeCode = 'C' Then 'Confirmed'
	Else Ev.RTWDateTypeCode
	End,																		--(19) Return to Work Status

	--I_STA_LVE = 1, use Pending
	--I_STA_LVE = 2, use Denied
	--I_STA_LVE = 3 or 6, use Approved
	--I_STA_LVE = 4, use Cancelled
	--I_STA_LVE = 5 or 7, use Cancelled

	 TLS.LeaveStatus,															--(20) Period Status
 --Stuff(( Select ( ',' + SRL.Description)
 --	From @StatusReasonList SRL
	--Where SRL.EventID= L.EventID
	--And SRL.PeriodId= L.PeriodID
	--And SRL.Status = TLS.LeaveStatus
	--Order By SRL.Description
	--For XML Path ('')) ,1,1,''),								                --(21) Period Status Reason
	 srslf.StuffedStatusReason,													--(21) Period Status Reason
-- Stuff(( Select ( ',' + PL.Description)
--    From @ProtectionsList PL
--	Where PL.EventID= L.EventID
--	And PL.PeriodId= L.PeriodID
--	And PL.Status = TLS.LeaveStatus
--	Order By PL.Description
--For XML Path ('')) ,1,1,''),								                --(22) Protections
	prlf.StuffedProtection,													--(22) Protections

	Null,																		--(23)
	Null,																		--(24)
	Null, --(25) Leave Specialist   (DataIOClaimantInfo CLI)

	RTRIM(RTRIM(TCS2.ManagerFirstName) + ' ' + RTRIM(TCS2.ManagerLastName)),	--(26) Manager Name
	TCS2.ManagerEmail,															--(27) Managers Email Address
	MNum.ManagersPhoneNumber,													--(28) Managers Phone Number
	TCSDemo.WorkStateProvince,													--(29) Work State
	ENum.EmployeeHomeNumber,													--(30) Employee Home Number

    Null --(31) Maternity Actually Delivery Date (BAS)
	,Ev.OpenLeaveIndicatorCode													--(70) OpenLeaveIndicatorCode (used in Track changes)

From DataIOFMLEvent Ev

Inner Join DataIOFMLLeave L
	On L.mapJobID = Ev.mapJobID
	And L.EventID = Ev.EventID

inner join dbo.DataIOFMLRefReasonForLeave RFL
	on RFL.mapJobID = Ev.mapJobID
	and RFL.ID = Ev.ReasonForLeaveID

Inner Join DataIOFMLEmployee Emp
	On	Emp.mapJobID = Ev.mapJobID
	And	Emp.PartyID = Ev.EmployeePartyID

Inner Join DataIOFMLPolicyHolderReportGroup Rg
	On Rg.mapJobID = Emp.mapJobID
    And Rg.ReportGroupID = Emp.ReportGroupID

left join #StatusReasonStatusListFinal srslf
	on L.EventID = srslf.EventID
		and L.PeriodID = srslf.PeriodID

left join #ProtectionReasonListFinal prlf
	on l.eventID = prlf.EventID
		and l.PeriodID = prlf.PeriodID

Inner JOIN #TmpLeaveStatus TLS
	on TLS.EventID = L.EventID
	and TLS.PeriodID = L.PeriodID
	and TLS.ChangeDate >= @dteReportBeginDate
	and TLS.ChangeDate <= @dteReportEndDate

Left Outer Join DataIOFMLRefLeaveClassification CL
	On	CL.mapJobId = Ev.mapJobId
	And CL.ClassificationID = L.ClassificationID

left join DataIOTCSDemo TCSDemo
	On Emp.mapJobID = TCSDemo.mapJobId
	and Emp.TaxPayerID = TCSDemo.EmployeeTaxpayerID

left join DataIOTCSFMLA2 TCS2
	On TCSDemo.mapJobID = TCS2.mapJobId
	and TCSDemo.EmployeeID = TCS2.EmployeeID

left join #TmpEmployeeHomeNumber ENum
	On TCSDemo.mapJobID = ENum.mapJobId
	and TCSDemo.EmployeeID = ENum.EmployeeID

left join #TmpManagersPhoneNumber MNum
	On TCSDemo.mapJobID = MNum.mapJobId
	and TCSDemo.EmployeeID = MNum.EmployeeID

where  Ev.mapJobId =  @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Error Out Cancalled in Error
*******************************************************************/

 SET @varLogMsg = '  Error Out Cancalled in Error - mapErrorCode 99'          

 UPDATE D          
 SET mapErrorCode = 99          
 FROM DataIOGenericFMLA D      
 Join DataIOFMLLeaveProtectionStatus LPS
	On LPS.mapJobId  = D.mapJobId
	and LPS.EventID  = D.KeyField1
	and	LPS.PeriodID = D.KeyField2
	and LPS.ProtectionStatusDescription = 'CANCELLED-ERROR'
 WHERE D.mapJobId = @intJobID          

 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg     

/******************************************************************
  Claim Record Mapping - 6 - Customer Care Specialist
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 6 - Customer Care Specialist'

UPDATE D
SET
Field25 = RTRIM(ME.NameLast) + ', ' + RTRIM(ME.NameFirst)		--(25) Leave Specialist   (DataIOClaimantInfo CLI)
FROM DataIOGenericFMLA D
INNER JOIN DataIOFMLEvent Ev
	On	D.mapJobId = Ev.mapJobId
    And	D.KeyField1 = Ev.EventID

INNER JOIN DataIOMember ME
  ON Ev.UpdateUserID = ME.LoginUserName
  AND Ev.mapJobID = ME.mapJobID

WHERE Ev.mapJobID = @intJobID

--UPDATE D SET Field25 = RTRIM(ME.NameLast) + ', ' + RTRIM(ME.NameFirst)		--(25) Leave Specialist   (DataIOClaimantInfo CLI)
--FROM DataIOGenericFMLA D
----Inner Join DataIOFMLEvent E
----	ON D.KeyField1 = E.EventID
----	AND D.mapJobID = E.mapJobID
--Inner Join DataIOFMLEventSTDClaim S
--	On	D.mapJobId = S.mapJobId
--    And	D.KeyField1 = S.EventID
--INNER JOIN DataIOClaim C
--	ON S.ClaimId = C.ClaimID
--	AND D.mapJobID = C.mapJobID
--INNER JOIN DataIOMember ME
-- ON C.UserID = ME.LoginUserName
--  AND D.mapJobID = ME.mapJobID
--WHERE D.mapJobID = @intJobID
----AND D.mapRecordType = 'CLM'
-- AND ME.LoginUserName IS NOT NULL

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Claim Record Mapping - 7 - Maternity Actually Delivery Date
*******************************************************************/

SET @varLogMsg = 'Claim Record Mapping - 6 - Maternity Actually Delivery Date'

UPDATE D
SET
	Field31 = CI.ActualMaternityDeliveryDate						--(31) Maternity Actually Delivery Date (BAS)
FROM DataIOGenericFMLA D

Inner Join DataIOFMLEventSTDClaim S
	On	D.mapJobId = S.mapJobId
    And D.Keyfield1 = S.EventID

INNER JOIN DataIOClaimantInfo CI
	ON S.ClaimID = CI.ClaimID
	AND D.mapJobID = CI.mapJobID

WHERE D.mapJobID = @intJobID
and CI.ActualMaternityDeliveryDate is not Null

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

/******************************************************************
  Claim Record Mapping - 8 - Event ClaimID
*******************************************************************/
SET @varLogMsg = 'Claim Record Mapping - 6 - Event ClaimID'

UPDATE D
SET
	EventClaimID = S.ClaimID		-- EventClaimID
FROM DataIOGenericFMLA D

Inner Join DataIOFMLEventSTDClaim S
	On	D.mapJobId = S.mapJobId
    And	D.KeyField1 = S.EventID

WHERE D.mapJobID = @intJobID

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg

END TRY

BEGIN CATCH
   --Set the SP Name
   SELECT @varSPName = OBJECT_NAME(@@PROCID)

   -- Store the Error Message in the var
   SELECT @varMessage = 'Error Number is:' + + Cast(ERROR_NUMBER()  as varchar) + ';Error Message is: ' + ERROR_MESSAGE() + ';Error At Line:' + Cast(ERROR_LINE()  as varchar)

   --This will Raise the Error with the SP Name :: Error Message Set Above
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')

   /*************************************************************************
         Log Error and Conclude Job Logging to mapDataProcessorMonitor
	*************************************************************************/
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0

   RAISERROR(@varMessage, 16, 1)

END CATCH;
End

go
dba.stagetodbo
go
