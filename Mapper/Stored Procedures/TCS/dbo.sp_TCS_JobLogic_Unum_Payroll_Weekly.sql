Create Procedure stage.sp_TCS_JobLogic_Unum_Payroll_Weekly                      
      (                          
       @intClientID  as int,                          
       @intJobID   as int,                          
       @intSystemID  as int,                          
       @intJobRunLogID  as int,                          
       @intTestMode  as int,                          
       @intAuditMode  as int,                          
       @intTrackChanges as int                          
      )                          
                          
                          
As                          
Begin                          
                          
/******************************************************************                          
Purpose : This Proc will run job-specific logic for Unum Group Payroll                          
                          
Inputs : ClientID                          
   JobID                          
   TestMode                          
   AuditMode                          
   TrackChanges                          
                            
Returns : None                          
                          
Authors : Ray Shannon 02-March-2017                          
                          
History :                          
                            
Notes : (Copy of Dr Pepper Payroll)                            
                          
*******************************************************************/                          
       
Declare @intError    int                          
Declare @varMessage    varchar(255)                          
Declare @varSPName    varchar(50)                          
                          
Declare @varStoredProc   varchar(200)                          
Declare @varLogMsg    varchar(500)                          
Declare @vcRegValue    varchar(255)                            
Declare @RunDate    VarChar (8)                          
Declare @key     varchar(30)                            
Declare @intArchiveLoadLogID int                          
                          
/*                          
 Declare @intClientID  int                          
 Declare @intJobID   int                          
 Declare @intJobRunLogID  int                          
 Declare @intTestMode  int                          
 Declare @intAuditMode  int                          
 Declare @intTrackChanges int                          
                          
 Set  @intClientID  = 20015                          
 SET  @intJobID    = 1766                          
 SET  @intJobRunLogID  = -1                          
 SET  @intTestMode   = 1                          
 SET  @intAuditMode  = 0                          
 SET  @intTrackChanges = 0                          
*/                          
                          
                          
Set @varStoredProc = 'sp_TCS_JobLogic_Unum_Payroll'                           
                          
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
 Set @runDate = Convert (VarChar(8),GetDate(),112)                          
End                          
Else                          
Begin                          
 Set @runDate = Convert (VarChar(8),Cast (@vcRegValue As DateTime),112)                          
End                          
                          
Set @vcRegValue = NULL                          
                           
Set @varLogMsg = @varLogMsg + ' - ' +@RunDate                          
                          
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                             
                          
If @@ERROR != 0                             
Begin             
 Set @intError = 1                            
 Goto ERRORHANDLER                            
End                          
                          
/*************************************************************************                            
 Get Last Load Loag Id                          
*************************************************************************/                            
                            
Exec sp_mapGetDBRegValue @intClientID,                             
 @intJobID,                             
 'RestoreArchiveFromLoadLogID',                            
 @vcRegValue OUTPUT                            
                                   
Set @intArchiveLoadLogID = IsNull(@vcRegValue,-1)                            
            
            
/****************************************            
Building Temp Tables            
****************************************/            
 SELECT DISTINCT       
 EmployeeTaxpayerID,      
 EmployeeID      
 INTO #TmpEmpID      
 FROM ArchiveUnumTCSDemoHistory      
 WHERE mapArchiveIsCurrent = 1      
 AND CustomerNumber =      
 (      
   SELECT SourceExternalID FROM mapEmployers      
   WHERE mapEmployersID = @intClientID      
 )      
        
       
 select Distinct           
  C.ClaimID,           
  Convert(VarChar(10),          
  CAST(CP.ExtractDate as DATE),112) AS EXTRACTDATE,           
  Convert(VarChar(10),CP.PaymentPeriodBeginDate,112) as BEGINDATE,           
  Convert(VarChar(10),CP.PaymentPeriodEndDate,112) AS ENDDATE,      
  convert(varchar(10),CASE --NonPayablePeriodBeginDate      
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                             
  convert(varchar(10),CPD.BeginDate,112)      
  end) as       NonPayablePeriodBeginDate ,      
  convert(varchar(10),CASE --NonPayablePeriodEndDate      
 WHEN COMPRef.ComponentCode in ('NPP') AND CP.PaymentPeriodBeginDate <= CPD.BeginDate and CP.PaymentPeriodEndDate >= CPD.EndDate  THEN                             
  convert(varchar(10),CPD.EndDate,112)      
  end) as       NonPayablePeriodEndDate       
      
           
 INTO #TmpCLD          
           
 From DataIOClaimPayment CP                          
  Inner Join DataIOClaim C                          
   On CP.ClaimID = C.ClaimID                          
   And CP.SubscriberID = C.SubscriberID                          
   And CP.mapJobID = C.mapJobID                       
  Inner Join DataIOMember ME                          
   On CP.SubscriberID = ME.SubscriberID                          
   And CP.mapJobID = ME.mapJobID                          
  Inner Join DataIOIndividualAgreement IA                            
   On C.SubscriberID = IA.SubscriberID                            
   And C.ClaimID = IA.ClaimID                            
   And C.mapJobID = IA.mapJobID            
  Inner Join DataIOClaimantInfo CLI            
   On CLI.SubscriberID = C.SubscriberID            
   And CLI.ClaimID = C.ClaimID            
   And CLI.mapJobID = C.mapJobID            
  INNER JOIN DataIOClaimPaymentDetail CPD                         
   ON CP.SubscriberID = CPD.SubscriberID                        
   AND CP.ClaimID = CPD.ClaimID                        
   AND CP.mapJobID = CPD.mapJobID                 
  INNER JOIN basComponentRefTable COMPRef                                
  ON CPD.ComponentCode = COMPRef.ComponentCode AND CPD.mapJobID = COMPRef .mapJobID                             
  Left Join DataIOIndividualPlan IP            
   On IP.mapJobID = C.mapJobID            
   And IP.ClaimID = C.ClaimID                          
           
 Where CP.mapJobID = @intJobID            
 AND CP.ServiceTypeCode in ('PYL')            
 And CP.ClaimPaymentAmount <> 0                        
 And Convert(VarChar(10),CP.ExtractDate,112) >= Convert(VarChar(10),DATEADD(DAY, (-7-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)          
 AND Convert(VarChar(10),CP.ExtractDate,112) <= Convert(VarChar(10),DATEADD(DAY, (6-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)          
 And IA.PolicyId in ( '00599955')            
 AND IA.PayGroupID = '003'                 
 Order BY C.ClaimID, BeginDate asc          
          
      
select ClaimID,      
 ExtractDate,      
 BeginDate,      
 EndDate,      
 NonPayablePeriodBeginDate,      
 NonPayablePeriodEndDate      
into #tmpCLDPart2      
from #TmpCLD      
where NonPayablePeriodBeginDate is not null      
order by ClaimID, BeginDate asc      
      
      
insert into #tmpCLDPart2      
select ClaimID,      
 ExtractDate,      
 BeginDate,      
 EndDate,      
 convert(varchar(10),null) as NonPayablePeriodBeginDate,      
 convert(varchar(10),null) as NonPayablePeriodEndDate      
from #tmpCLD      
where not exists (select *      
    from #tmpCLDPart2      
    where #tmpCLDPart2.ClaimID = #tmpCLD.ClaimID)      
      
      
          
/************************************          
Build Temp Table #Dates          
***********************************/          
          
create table #Dates            
(          
 ClaimID int,          
 WeekNumber int,            
 BeginDate  date,            
 EndDate   date,      
 NonPayableBeginDate date,      
 NonPayableEndDate date,      
 DaysInIndexWeek int,      
 NonPayableDaysInIndexWeek int,      
 TotalDays int         
)       
  SET DATEFIRST 6; -- setting 1st day of week to Saturday            
declare ClaimIDCur Cursor For          
Select ClaimID, BeginDate, EndDate from #tmpCLDPart2
 Where ClaimID not in ('104707682','104714507')          
          
declare @ClaimID int               
declare @BeginDate Date          
declare @EndDate Date          
          
declare @RangeBeginDate date            
declare @RangeEndDate date              
declare @IndexBeginDate date            
declare @IndexEndDate date             
          
      
Open ClaimIDCur          
Fetch Next from ClaimIDCur into @ClaimID,@BeginDate, @EndDate            
       
While(@@FETCH_STATUS = 0)          
begin          
 select @RangeBeginDate =  Convert(VarChar(10),@BeginDate ,112)          
 select @RangeEndDate =  Convert(VarChar(10),@EndDate,112)          
 select @IndexBeginDate =  Convert(VarChar(10),@BeginDate,112)            
 select @IndexEndDate =  Convert(VarChar(10),@EndDate,112)           
           
declare @MaxInt int = DATEPART(WEEK, @RangeEndDate) - DATEPART(WEEK, @RangeBeginDate) + 1          
declare @Index int = @MaxInt          
       
 while (@Index >= 1)        
begin        
 insert into #Dates        
 select @ClaimID as ClaimID,      
 @Index,      
 case -- start Date of Payment     
 when @Index = 1 then @RangeBeginDate       
 when @Index = @MaxInt and DATEPART(DW, @RangeEndDate) = 1  Then  @RangeEndDate      
 when @Index = @MaxInt and DATEPART(DW, @RangeEndDate) <> 1  Then DATEADD(wk, DATEDIFF(wk, 6, @RangeEndDate), 5)      
 else dateAdd(day,-7,(select #Dates.BeginDate from #Dates where #Dates.WeekNumber = @Index + 1 and ClaimID = @ClaimID))end,--@IndexEndDate END,      
     
 case -- end Date of Payment      
 When @Index = @MaxInt Then @RangeEndDate        
 else dateAdd(day,-1,(select #Dates.BeginDate from #Dates where #Dates.WeekNumber = @Index + 1 and ClaimID = @ClaimID))end,--@IndexBeginDate End        
 null as NonPayableBeginDate,      
 null as NonPayableEndDate,      
 0 as DaysInIndexWeek,      
 0 as NonPayableDaysInIndexWeek,      
 0 as TotalDays
     
      
 select @Index = @Index - 1      
      
end        
            
update #Dates      
set NonPayableBeginDate = #tmpCLDPart2.NonPayablePeriodBeginDate,      
 NonPayableEndDate = #Dates.EndDate      
from #tmpCLDPart2      
where #Dates.ClaimID = #tmpCLDPart2.ClaimID      
and #tmpCLDPart2.NonPayablePeriodBeginDate is not null      
and #tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate      
and #tmpCLDPart2.NonPayablePeriodBeginDate <= #Dates.EndDate      
and #tmpCLDPart2.NonPayablePeriodEndDate > #Dates.EndDate      
      
update #Dates      
set NonPayableBeginDate = #Dates.BeginDate,      
 NonPayableEndDate = #tmpCLDPart2.NonPayablePeriodEndDate      
from #tmpCLDPart2      
where #Dates.ClaimID = #tmpCLDPart2.ClaimID      
and #tmpCLDPart2.NonPayablePeriodBeginDate is not null      
and #tmpCLDPart2.NonPayablePeriodBeginDate < #Dates.BeginDate      
and #tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate      
and #tmpCLDPart2.NonPayablePeriodEndDate >= #Dates.BeginDate      
      
update #Dates      
set NonPayableBeginDate = #Dates.BeginDate,      
 NonPayableEndDate = #Dates.EndDate      
from #tmpCLDPart2      
where #Dates.ClaimID = #tmpCLDPart2.ClaimID      
and #tmpCLDPart2.NonPayablePeriodBeginDate is not null      
and #tmpCLDPart2.NonPayablePeriodBeginDate < #Dates.BeginDate      
and #tmpCLDPart2.NonPayablePeriodEndDate > #Dates.EndDate      
      
update #Dates      
set NonPayableBeginDate = #tmpCLDPart2.NonPayablePeriodBeginDate,      
 NonPayableEndDate = #tmpCLDPart2.NonPayablePeriodEndDate      
from #tmpCLDPart2      
where #Dates.ClaimID = #tmpCLDPart2.ClaimID      
and #tmpCLDPart2.NonPayablePeriodBeginDate is not null      
and #tmpCLDPart2.NonPayablePeriodBeginDate >= #Dates.BeginDate      
and #tmpCLDPart2.NonPayablePeriodEndDate <= #Dates.EndDate      
      
update #Dates      
--set NonPayableDaysInIndexWeek = datediff(dd,dateadd(dd,-1,NonPayableBeginDate), NonPayableEndDate)      
--where NonPayableBeginDate is not null      
set NonPayableDaysInIndexWeek = (DATEDIFF(dd, NonPayableBeginDate, NonPayableEndDate) + 1) -(DATEDIFF(wk, NonPayableBeginDate, NonPayableEndDate) * 2) -(CASE WHEN DATENAME(dw, NonPayableBeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, NonPayableEndDate) = 'Saturday' THEN 1 ELSE 0 END)    
where NonPayableBeginDate is not null        
     
  Fetch Next from ClaimIDCur into @ClaimID,@BeginDate, @EndDate           
END          
CLOSE ClaimIDCur          
DEALLOCATE ClaimIDCur          
      
      
  update #Dates      
  --set DaysInIndexWeek = datediff(dd,dateadd(dd,-1,BeginDate), EndDate)      
  set DaysInIndexWeek = (DATEDIFF(dd, BeginDate, EndDate) + 1) -(DATEDIFF(wk, BeginDate, EndDate) * 2) -(CASE WHEN DATENAME(dw, BeginDate) = 'Sunday' THEN 1 ELSE 0 END) -(CASE WHEN DATENAME(dw, EndDate) = 'Saturday' THEN 1 ELSE 0 END)      
      
update #Dates      
set DaysInIndexWeek = DaysInIndexWeek - NonPayableDaysInIndexWeek      
      
      
  create table #ClaimIDsWithTotalDays      
  (      
 ClaimID  int,      
 TotalDays int      
  )      
      
  insert into #ClaimIDsWithTotalDays      
  select ClaimID      
 ,sum(DaysInIndexWeek)      
  from #Dates      
  group by ClaimID      
      
  update #Dates      
  set TotalDays = #ClaimIDsWithTotalDays.TotalDays      
  from #ClaimIDsWithTotalDays      
  where #Dates.ClaimID = #ClaimIDsWithTotalDays.ClaimID      
      
  create table #ClaimsWithAmounts      
  (      
 ClaimID  int,      
 WeekNumber int,      
 BeginDate  date,            
 EndDate   date,      
 OriginalAmount decimal(15,2),      
 AllocatedAmount decimal(15,2)      
  )      
      
  insert into #ClaimsWithAmounts      
  select CP.ClaimID,      
 CLD.WeekNumber,      
 CLD.BeginDate,      
 CLD.EndDate,      
 CP.ClaimPaymentAmount,      
 convert(decimal(15,2),CP.ClaimPaymentAmount * DaysInIndexWeek / TotalDays)      
  From DataIOClaimPayment CP                          
 Inner Join #Dates CLD          
  on CLD.ClaimID = CP.ClaimID                  
 Where CP.mapJobID = @intJobID            
 AND CP.ServiceTypeCode in ('PYL')            
  And CP.ClaimPaymentAmount <> 0                        
  And Convert(VarChar(10),CP.ExtractDate,112) >= Convert(VarChar(10),DATEADD(DAY, (-7-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)        
  AND Convert(VarChar(10),CP.ExtractDate,112) <= Convert(VarChar(10),DATEADD(DAY, (6-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)                            
      
      
  create table #ClaimsTotalsWithAmounts      
  (      
 ClaimID  int,      
 OriginalAmount decimal(15,2),      
 AllocatedAmount decimal(15,2)      
  )      
      
  insert into #ClaimsTotalsWithAmounts      
  select ClaimID,      
 OriginalAmount,      
 convert(decimal(15,2),sum(AllocatedAmount)) as AllocatedAmount      
  from #ClaimsWithAmounts      
  group by ClaimID,      
 OriginalAmount      
      
 update #ClaimsWithAmounts      
 set AllocatedAmount = #ClaimsWithAmounts.AllocatedAmount + #ClaimsTotalsWithAmounts.OriginalAmount - #ClaimsTotalsWithAmounts.AllocatedAmount      
 from #ClaimsTotalsWithAmounts      
 where #ClaimsWithAmounts.ClaimID = #ClaimsTotalsWithAmounts.ClaimID      
 and #ClaimsTotalsWithAmounts.OriginalAmount != #ClaimsTotalsWithAmounts.AllocatedAmount      
 and WeekNumber = (select min(WeekNumber)      
    from #ClaimsWithAmounts c2      
    where #ClaimsWithAmounts.ClaimID = c2.ClaimID)      
            
                          
/******************************************************************                          
Header Record Mapping                          
*******************************************************************/                          
Set @varLogMsg = 'Header Record Mapping'                           
                          
Select @key = 'HD'                          
                          
Insert Into DataIOGenericBAS (                          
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
 Field4)                          
Select Distinct                          
 @intJobID,                  -- mapJobID                          
 @intJobRunLogID,                -- mapJobRunLogID                          
 0,                    -- mapDirectionFlag                          
 @intSystemID,                 -- mapSystemID                          
 @intClientID,                 -- mapClientID                          
 'HD',                   -- mapRecordType                          
 NULL,                   -- mapActionCode                          
 NULL,                   -- mapErrorCode                          
 @key,                   -- KeyField1                          
 @key,                   -- KeyField2                          
 @key,                   -- KeyField3                          
 '01',                   -- Field1                
 'STD Claims',                 -- Field2                
 convert(char(8),@RunDate,112),             -- Field3                
 null                   -- Field4                
                          
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                                  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                          
If @@ERROR != 0                           
Begin                          
 Set @intError = 1                           
 Goto ERRORHANDLER                           
End                          
                          
                
                          
/******************************************************************                          
 Detail Mapping - Payments                          
*******************************************************************/                          
Set @varLogMsg = 'Detail Mapping - Payments'      
                  
Insert Into DataIOGenericBAS (                          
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
 Field10)                          
        
Select Distinct                        
 @intJobID,              -- mapJobID                        
 @intJobRunLogID,            -- mapJobRunLogID            
 0,                -- mapDirectionFlag                        
 @intSystemID,             -- mapSystemID                        
 @intClientID,             -- mapClientID                                   
 'DT',               -- mapRecordType                                     
 NULL,               -- mapActionCode                        
 NULL,               -- mapErrorCode                  
 CP.SubscriberID,            -- KeyField1                        
 CAST(CP.ClaimID as Varchar) + CAST(CWA.WeekNumber as VarChar), -- KeyField2                        
 CWA.BeginDate,             -- KeyField3                         
 '05',               -- RecordType (field1)                        
 RTRIM(EID.EmployeeID) AS EEID,         -- EmployeeID (field2)            
 RTRIM(ME.NameLast) + ', ' + RTRIM(ME.NameFirst),    -- Claimant Name(field3)                        
 case            
 when CP.PaymentTypeCode = 'RGR' THEN 'STD'            
 Else 'STDADJ' end,            -- Earning Code (field4)      
 CASE    
 WHEN CWA.AllocatedAmount >= 0 THEN RIGHT('00000000000' + Convert(varchar,(replace(CWA.AllocatedAmount,'.',''))),11)    
 ELSE RIGHT('000000000000' + Convert(varchar,replace((replace(CWA.AllocatedAmount,'.','')),'-','')),11) END,                                     
 Case When CWA.AllocatedAmount < 0 Then '-'                                 
 Else '+' END,             -- Amount Sign (field6)              
 Convert( char(8),CWA.BeginDate,112) AS BeginDate,    -- Begin Date (field7)            
 Convert(char(8),CWA.EndDate,112) as EndDate,     -- End Date (field8)      
 C.ClaimID,null             -- End Date (field8)            
        
From DataIOClaimPayment CP                          
 Inner Join DataIOClaim C                          
  On CP.ClaimID = C.ClaimID                          
  And CP.SubscriberID = C.SubscriberID                          
  And CP.mapJobID = C.mapJobID                       
 Inner Join DataIOMember ME                          
  On CP.SubscriberID = ME.SubscriberID                          
  And CP.mapJobID = ME.mapJobID                          
 Inner Join DataIOIndividualAgreement IA                            
  On C.SubscriberID = IA.SubscriberID                            
  And C.ClaimID = IA.ClaimID                            
  And C.mapJobID = IA.mapJobID            
 Inner Join DataIOClaimantInfo CLI            
  On CLI.SubscriberID = C.SubscriberID            
  And CLI.ClaimID = C.ClaimID            
  And CLI.mapJobID = C.mapJobID            
 Left Join DataIOFMLEmployee Emp                                              
  On Emp.mapJobID = CLI.mapJobID                                              
  And EMP.TaxPayerID = C.SubscriberID       -- Replace (Me.SSN,'-','')          
 INNER JOIN DataIOClaimPaymentDetail CPD                         
  ON CP.SubscriberID = CPD.SubscriberID                        
  AND CP.ClaimID = CPD.ClaimID                        
  AND CP.mapJobID = CPD.mapJobID          
 Inner Join #ClaimsWithAmounts CWA          
  on CWA.ClaimID = C.ClaimID      
 Left Join #tmpEmpID EID      
  on EID.EmployeeTaxPayerID = REPLACE(ME.SSN,'-','')                   
 --Inner Join #Dates CLD          
 -- on CLD.ClaimID = C.ClaimID                  
 Left Join DataIOIndividualPlan IP            
  On IP.mapJobID = C.mapJobID            
  And IP.ClaimID = C.ClaimID                          
 Where CP.mapJobID = @intJobID            
 AND CP.ServiceTypeCode in ('PYL')            
  And CP.ClaimPaymentAmount <> 0                        
  And Convert(VarChar(10),CP.ExtractDate,112) >= Convert(VarChar(10),DATEADD(DAY, (-7-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)        
  AND Convert(VarChar(10),CP.ExtractDate,112) <= Convert(VarChar(10),DATEADD(DAY, (6-DATEPART(dw, Convert(VarChar(10),@runDate,112)))%7, Convert(VarChar(10),@runDate,112)),112)                            
  And IA.PolicyId in ( '00599955')            
  AND IA.PayGroupID = '003'                
      
            
/***********           
Remove 0 amount records    
***********/          
    
Update DI    
set mapErrorCode = 99    
From DataIOGenericBAS DI     
where DI.Field5 = '00000000000'                  
and DI.mapJobID = @intJobID    
             
                       
                          
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                                       
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                           
                          
If @@ERROR != 0                           
Begin                          
 Set @intError = 1                           
 Goto ERRORHANDLER                           
End                          
                          
                   
                          
/******************************************************************                            
  Trailer Record Mapping                            
*******************************************************************/                            
Set @varLogMsg = 'Trailer Record Mapping'                                          
Select @key = 'T'                          
                          
Insert Into DataIOGenericBAS (                          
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
 Field4)                          
Select Distinct                            
 @intJobID,     -- mapJobID                            
 @intJobRunLogID,           -- mapJobRunLogID                            
 0,       -- mapDirectionFlag                            
 @intSystemID,    -- mapSystemID                            
 @intClientID,    -- mapClientID                            
 'TR',      -- mapRecordType                            
 NULL,      -- mapActionCode                            
 NULL,      -- mapErrorCode                            
 @key,      -- KeyField1                            
 @key,      -- KeyField2                            
 @key,      -- KeyField3                          
 '99',      -- RecordType                
 RIGHT('0000000000' + Convert(varchar,Count(*)),10),             -- File Count                
 RIGHT('000000000000000' + (REPLACE(Convert(varchar,SUM(cast(Field5 as decimal(18,2)))),'.','')),15), -- Amount                
 null                
From DataIOGenericBAS        
Where mapJobID = @intJobID         
 AND mapClientID = @intClientID         
 And mapRecordType = 'DT'         
 And mapErrorCode Is Null                  
      
                         
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar(10))                          
Exec sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg                             
      
      
drop table #Dates      
drop table #TmpCLD      
drop table #ClaimIDsWithTotalDays      
drop table #ClaimsWithAmounts      
drop table #ClaimsTotalsWithAmounts      
      
      
         
If @@ERROR != 0                          
 Begin                          
  Set @intError = 1                              
  Goto ERRORHANDLER                              
 End                          
                          
Return                          
                          
ErrorHandler:                          
 --Get the SP Name from the SysObjects Table                          
 Select @varSPName = Name                          
 From SysObjects                          
 Where ID = @@PROCID                          
                          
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
                           
                           
 RaisError(@varMessage, 16, 1)                          
                          
 Return                          
                          
End


go
dba.stagetodbo
go
