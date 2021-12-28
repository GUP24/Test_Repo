create procedure stage.sp_TCS_JobLogic_Humana_CustomReport_1666                                                                                              
      (                                                                                                
       @intClientID    as int,                                                                                                 
       @intJobID      as int,                                                                                              
       @intSystemID  as int,                                                                                              
       @intJobRunLogID  as int,                                                                                              
       @intTestMode    as int,                                                                                                
       @intAuditMode    as int,                                                                                                
       @intTrackChanges as int                                                                                                
      )                                                                                                
                                                                                              
                                                                                              
AS                                                                                              
                                                                                              
/******************************************************************                                                                                              
Purpose : This Proc will run job-specific logic for the Humana Custom FML Report                                                                                           
                                                                                              
Inputs  :   ClientID                                                                                              
   JobID                                                                                              
   TestMode                                                                                              
   AuditMode                                                                                              
   TrackChanges                                                                                              
                                                                                                
Returns :   None                                                                                              
                                                                                              
Authors : J Buckley   09/19/2011                                                                                              
                                                                                              
History:  P Killalea 04/30/2015  
    Changed Event ID Per QC#202640    
		  P Killalea 08/14/2015
	Commented out 365 day logic per Shawn QC#202640                                                                                        
                                                                                              
Notes:                                                                                                
                                                                                            
Example: EXECUTE [sp_TCS_JobLogic_Humana_CustomReport]   22035 ,1666 ,3  ,-1  ,0  ,0  ,1                                                                                            
*******************************************************************/                                       
                                                          
DECLARE @intError  int                         
DECLARE @varMessage    varchar(255)                                                                      
DECLARE @varSPName    varchar(50)                               
                              
DECLARE @varStoredProc   varchar(200)                                                                
DECLARE @varLogMsg    varchar(500)                                                                                          
DECLARE @nDetailRecordCount INT                                                                                              
                                                                                                         
DECLARE @vcRegValue VARCHAR(255)                                   
                                                                                                    
                                                                                            
DECLARE @dteCurrentDate VARCHAR(10)                                                                                                            
                                                                                  
DECLARE @dteRunDate    DATETIME                                                                                 
declare @intArchiveLoadLogID int                                                            
                                                            
                                                                                                
/*                                                                     
 DECLARE @intClientID  int                                                                                              
 DECLARE @intJobID   int                                                                                              
 DECLARE @intJobRunLogID  int                                                                                  
 DECLARE @intTestMode  int                                                                                              
 DECLARE @intAuditMode  int                                                                                              
 DECLARE @intTrackChanges int                                                                                              
                                                                                              
 SET  @intClientID  = 22035                                                                                           
 SET  @intJobID    = 1666                                                                                           
 SET  @intJobRunLogID  = -1                                                                                              
 SET  @intTestMode   = 1                                                                                              
 SET @intAuditMode  = 0                                                                                              
 SET  @intTrackChanges = 0                                                                                              
*/                                                                                   
                                                                                              
BEGIN TRY                                                                                              
                                                             
 Set @varSPName = object_name(@@procid)                                                                                           
                                                                           
          
EXEC sp_mapGetDBRegValue	@intClientID,
							@intJobID,
							'RestoreArchiveFromLoadLogID',
							@vcRegValue OUTPUT

SET @intArchiveLoadLogID = ISNULL(@vcRegValue,-1)
		                                                                                    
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
 SET @dteRunDate = GetDate()                                    
END                                                                                                          
ELSE                                   
BEGIN                                                                                                         
 SET @dteRunDate= CONVERT(datetime, @vcRegValue)                                                                        
END                                    
                                                                                                          
SET @vcRegValue = NULL                                          
                                                                                                   
                                                                                                               
SET @dteCurrentDate = CONVERT(varchar(10), @dteRunDate, 10)                                                                                      
                                                                                          
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg                                                                                                           
                                      
                                      
                                                     
                                                                  
/******************************************************************                                                                
  Create FMLA Report reason                                                                
*******************************************************************/                                                                
                                                                
SET @varLogMsg = 'Create FMLA Report reason'                                                                
		create table #ReportReasonList
		( 
		EventId INT, 
		PeriodId INT, 
		ReportReason VARCHAR(20), 
		Priority INT
		) 
 
		INSERT INTO #ReportReasonList 
		 (EventId, PeriodId, ReportReason, Priority)
		SELECT DISTINCT ACH.EventID,
			ACH.PeriodID,
			RefReason.OCIReason,  
			RefReason.Priority 
		FROM [DataIOFMLActionHistory_1666] ACH
		INNER JOIN FMLOCIRefReportReason_1666 RefReason
			ON ACH.[LeaveActionID] = RefReason.FMLLeaveActionID
		WHERE ACH.mapJobID=@intJobID AND ACH.PeriodID is not null

		create index ix_ReportReasonList_EventIDPeriodID on #ReportReasonList (EventID, PeriodID) 
                        
		create table #ReportReasonListFinal
		( 
		EventId INT, 
		PeriodId INT, 
		StuffedReason varchar(max)
		) 

		insert into #ReportReasonListFinal
		select EventID,
			PeriodID,
			STUFF( 
		  (SELECT  ( ',' + LST.ReportReason) 
		  FROM #ReportReasonList LST 
		  WHERE LST.EventID= rrl.EventID AND LST.PeriodId= rrl.PeriodID 
		  ORDER BY LST.Priority 
		  FOR XML PATH('') 
		  ) 
		 ,1,1,'')	
		from #ReportReasonList rrl

		create index ix_ReportReasonListFinal_EventIDPeriodID on #ReportReasonListFinal (EventID, PeriodID)
                                                                  
                                
 Exec sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                                                     
                                                  
                                                  
/******************************************************************                                                                
  Store the Status reason                                                            
*******************************************************************/                                             
                                                                
SET @varLogMsg = 'Store the Status reason'                       
                                                                
create table #StatusReasonList		                                                        
(
EventId INT,                                                                
PeriodId INT,                               
StatusReason VARCHAR(100),              
ProtectionType VARCHAR(100),
CurrentStatus varchar(20)                                                   

)
--DECLARE @StatusReasonList TABLE                                                                
--(                                                                
--EventId INT,                                                                
--PeriodId INT,                               
--StatusReason VARCHAR(100),              
--ProtectionType VARCHAR(100)                                                   
--)                                        
                                                                
INSERT INTO #StatusReasonList                                                                                         
SELECT DISTINCT LVE.EventID,LVE.PeriodID,PRTSTRSN.ShortDescription, PRT.ShortDescription , LVE.CurrentStatus                                                  
FROM DataIOFMLLeave_1666 LVE                                                  
	INNER JOIN DataIOFMLLeaveProtectionStatus_1666 LVEPS  
		ON LVEPS.EventID = LVE.EventID 
			AND LVEPS.PeriodID  =LVE.PeriodID 
			AND LVEPS.ProtectionStatusDescription = LVE.CurrentStatus 
			and LVEPS.mapJobID = @intJobID                                                 
	LEFT JOIN DataIOFMLRefLeaveProtectionType_1666 PRT 
		ON PRT.ProtectionTypeID = LVEPS.ProtectionTypeID 
			and PRT.mapJobID = @intJobID                                                     
	INNER JOIN DataIOFMLRefProtectionStatusReason_1666 PRTSTRSN 
		ON PRTSTRSN.ID = LVEPS.ProtectionStatusReasonID 
			and PRTSTRSN.mapJobID = @intJobID                                                            
WHERE LVE.mapJobID=@intJobID                                        

		create index ix_StatusReasonList_EventIDPeriodID on #StatusReasonList (EventID, PeriodID) 
                                             
                                                  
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
		  SELECT DISTINCT ( ',' + LST.StatusReason)                        
		  FROM #StatusReasonList LST                                                                 
		  WHERE LST.EventID= srl.EventID AND LST.PeriodId= srl.PeriodID                                                               
		  FOR XML PATH('')              
		  )              
		 ,1,1,'')                                                                         
	from #StatusReasonList srl
                       
		create index ix_StatusReasonListFinal_EventIDPeriodID on #StatusReasonStatusListFinal (EventID, PeriodID)

create table #StatusReasonProtectionTypeListFinal		                                                        
(
EventId INT,                                                                
PeriodId INT,                               
ProtectionTypeReason VARCHAR(max)                                              

)
							                      
	insert into #StatusReasonProtectionTypeListFinal
	select EventID,
		PeriodID,
		 STUFF(       
		  (              
		  SELECT DISTINCT ( ',' + LST.ProtectionType)                        
		  FROM #StatusReasonList LST                                                                 
		  WHERE LST.EventID= srl.EventID AND LST.PeriodId= srl.PeriodID AND srl.CurrentStatus IN ('Approved','Pending')                                                           
		  FOR XML PATH('')              
		  )              
		 ,1,1,'')                                                         
	from #StatusReasonList srl
                       
		create index ix_ProectionTypeListFinal_EventIDPeriodID on #StatusReasonProtectionTypeListFinal (EventID, PeriodID)
                                             
 Exec sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                                                     
                                                  
                                                  
                       
/******************************************************************                                                          
                                         
Error Closed Leaves which have already been reported for a week                                  
*********************************************************************/                                  
                                   
                              
                                                          
SET @varLogMsg = 'Get Closed Leaves which have already been reported for a week'                                                          
                                                             
create table #ClosedList
(
EventId VARCHAR(30)  primary key                                                   

)                                                             
--DECLARE @ClosedList TABLE                                                              
--(                             
--EventId VARCHAR(30)                                                     
                                              
--)                                            
INSERT INTO #ClosedList                                
                                 
SELECT DISTINCT                             
 KeyField1                              
FROM                                   
 ArchiveDataIOGenericFMLA_1666History                          
WHERE                                mapJobID=@intJobID                                   
AND                          
 mapRecordType='ClosedLVE'                          
AND mapArchiveBeginLogID <= @intArchiveLoadLogID
and mapArchiveEndLogID >= @intArchiveLoadLogID                     
--AND                      
-- mapArchiveIsCurrent=1                                    
AND                      
mapArchiveBeginDate < DATEADD(DAY,-7,convert(datetime,convert(varchar(50),GETDATE(),112)))                                  
                                                  
create table #LeaveClassification
(
	mapJobID int,
	ClassificationID int,
	LongDescription varchar(60)
)
							   
insert into #LeaveClassification
select mapJobID,
	ClassificationID,
	LongDescription
from DataIOFMLRefLeaveClassification_1666                                        
where mapjobID = @intJobID                                                              
                   
create index ix_LeaveClassification_ClassificationID on #LeaveClassification (ClassificationID) include (LongDescription)
 	
create table #ReasonForLeave
(
	mapJobID int,
	ID int,
	ShortDescription varchar(20)
)

insert into #ReasonForLeave
select mapJobID,
	ID,
	ShortDescription
from DataIOFMLRefReasonForLeave_1666
where mapJobID = @intJobID

create index ix_ReasonForLeave_ID on #ReasonForLeave (ID) include (ShortDescription)
                                                  
                                        
/******************************************************************                                                        
  Add the Header Record                                             
*******************************************************************/                                                                                          
                                                                 
Set @varLogMsg = 'Header Record Mapping'                                                              
                                         
INSERT INTO DataIOGenericFMLA_1666                                                              
 (                                                              
 mapJobID,                                                              
 mapJobRunLogID,                                                              
 mapDirectionFlag,                                                
 mapSystemID,                                                              
 mapClientID,                                                              
 mapRecordType,                                                              
 KeyField1,                                                              
 KeyField2,                                                              
 KeyField3,                                                              
 Field1,                                                              
 Field2                                                     
 )                                                              
                                                                                               
SELECT DISTINCT                                                              
 @intJobID,                                                              
 @intJobRunLogID,                                         
 '0',                                                              
 @intSystemID,                                                              
 @intClientID,                                                              
 'H',                                                              
 'H',                     
 'H',                                                              
 'H',                                                                
 'H',                                                               
 REPLACE(CONVERT(varchar(10), GetDate(), 110),'-','')                                                                  
                                                               
 Exec sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                          
                                                              
                                                                                    
/******************************************************************                                                                                                          
  Add the FML Records                                                               
*******************************************************************/                                                                                          
SET @varLogMsg = 'FMLA record Mapping'                                                                
                                                
INSERT INTO DataIOGenericFMLA_1666                                                                                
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
 [field20] ,                                      
 [Field21],                                                                  
 [Field22],                      
 [Field23]                                                                               
)                                                                                        
 SELECT DISTINCT                                                                                               
 @intJobID,                                             
 @intJobRunLogID,                                            
 '0',                                                                                               
 @intSystemID,            
 @intClientID,                                                                                               
 'D',                                                                                              
 CAST(LVE.EventID AS VARCHAR) + '-' + CAST(LVE.PeriodID AS VARCHAR),                                                                   
 ISNULL(LVEIMI.IntermittentAbsenceID,'0'),                                                   
 ISNULL(LVEIMI.IntermittentAbsenceID,'0'),              
 'D',                                                                    
 NULL,                                  
 --CAST(REPLACE(STR((LVE.EventID),13),' ','0') AS VARCHAR) + '-' + CAST(LVE.PeriodID AS VARCHAR),    --Old Row 4/30 QC#202640  
 CAST(REPLACE(STR((LVE.EventID),12),' ','0') AS VARCHAR) + '-' + RIGHT('00'+CAST(LVE.PeriodID AS VARCHAR), 2),    --PK Added 4/30 QC#202640                           
			RRLF.StuffedReason,
 --STUFF(              
 -- (SELECT  ( ',' + LST.ReportReason)                                                                
 -- FROM #ReportReasonList LST                                                                 
 -- WHERE LST.EventID= LVE.EventID AND LST.PeriodId= LVE.PeriodID                                                                
 -- ORDER BY LST.Priority                                                                
 -- FOR XML PATH('')              
 -- )              
 --,1,1,''),                                                                
 EM.LastName,                                                                 
 EM.FirstName,                                  
 CASE              
  WHEN LEN(EM.EmployeeID) = 9 THEN '0' + EM.EmployeeID                                  
  WHEN LEN(EM.EmployeeID) = 8 THEN '00' + EM.EmployeeID                                  
  WHEN LEN(EM.EmployeeID) = 7 THEN '000' + EM.EmployeeID                                  
  WHEN LEN(EM.EmployeeID) = 6 THEN '0000' + EM.EmployeeID                                  
  WHEN LEN(EM.EmployeeID) = 5 THEN '00000' + EM.EmployeeID                                  
  WHEN LEN(EM.EmployeeID) = 4 THEN '000000' + EM.EmployeeID                                  
  WHEN LEN(EM.EmployeeID) = 3 THEN '0000000' + EM.EmployeeID                                  
  WHEN LEN(EM.EmployeeID) = 2 THEN '00000000' + EM.EmployeeID                                  
  ELSE EM.EmployeeID                                  
 END,                                  
 CASE WHEN EV.RequestDate='3000-12-31' THEN NULL ELSE SUBSTRING(EV.RequestDate, 6, 2) + '/' + Substring(EV.RequestDate, 9, 2) + '/' + Substring(EV.RequestDate, 1, 4) END,                                          
 RSN.ShortDescription,                                                                    
 CASE               
  WHEN lve.PeriodTypeCode = 'INT' THEN 'Intermittent'                                                                    
  WHEN lve.PeriodTypeCode = 'RED' THEN 'Reduced'                                                                    
  ELSE lve.PeriodTypeCode               
 END,                                  
                    
 CASE               
  WHEN lve.PeriodTypeCode = 'RED' THEN REPLACE(STR(CAST(LVE.HoursPerWeekScheduledOffQuantity as DECIMAL)*100,6),' ','0')                                  
  ELSE '000000'               
 END,                                  
 LVECLS.LongDescription,                                             
 CASE            
  WHEN LVE.BeginDate='3000-12-31' THEN NULL ELSE SUBSTRING(LVE.BeginDate, 6, 2) + '/' + Substring(LVE.BeginDate, 9, 2)+ '/' + Substring(LVE.BeginDate, 1, 4)            
  END,                                            
 CASE               
  WHEN LVE.EndDate ='3000-12-31' THEN NULL ELSE SUBSTRING(LVE.EndDate, 6, 2) + '/' + Substring(LVE.EndDate, 9, 2)  + '/' + Substring(LVE.EndDate, 1, 4)               
 END,                                            
 CASE             
 WHEN EV.RTWDate ='3000-12-31' THEN NULL ELSE SUBSTRING(EV.RTWDate, 6, 2) + '/' + Substring(EV.RTWDate, 9, 2) + '/' + Substring(EV.RTWDate, 1, 4)            
 END ,                                            
 CASE               
  WHEN EV.RTWDate IS NULL AND EV.RTWDateTypeCode = 'P' THEN NULL                                                                    
  WHEN ev.RTWDateTypeCode = 'P' THEN 'Projected'                                                    
  WHEN ev.RTWDateTypeCode = 'V' THEN'Verified'                                         
  WHEN ev.RTWDateTypeCode = 'C' THEN 'Confirmed'                                                                    
 END,                                                                    
LVE.CurrentStatus,  
SRSLF.StuffedStatusReason,                                                                  
 --STUFF(              
 -- (              
 -- SELECT DISTINCT ( ',' + LST.StatusReason)                        
 -- FROM @StatusReasonList LST                                                                 
 -- WHERE LST.EventID= LVE.EventID AND LST.PeriodId= LVE.PeriodID                                                               
 -- FOR XML PATH('')              
 -- )              
 --,1,1,''),    
 PTSLF.ProtectionTypeReason,                                                                     
 --STUFF(       
 -- (              
 -- SELECT DISTINCT ( ',' + LST.ProtectionType)                        
 -- FROM @StatusReasonList LST                                                                 
 -- WHERE LST.EventID= LVE.EventID AND LST.PeriodId= LVE.PeriodID AND LVE.CurrentStatus IN ('Approved','Pending')                                                           
 -- FOR XML PATH('')              
 -- )              
 --,1,1,''),                                                          
 CASE               
  WHEN LVEIMI.BeginDate IS NOT NULL THEN                                                 
   CONVERT(VARCHAR(10),LVEIMI.BeginDate,101) + ','                                 
   +  STUFF(SUBSTRING(CONVERT(VARCHAR,LVEIMI.BeginDate,9),13,14),9,4,' ') + '_'                                 
   +  STUFF(SUBSTRING(CONVERT(VARCHAR,LVEIMI.EndDate,9),13,14),9,4,' ') + ';'                                 
   + CAST(LVEIMI.HoursAbsentQuantity AS VARCHAR)                                
                              
 END,                                      
 EV.OpenLeaveIndicatorCode   ,                              
 LVEIMI.BeginDate,                                      
 CAST(LVE.EventID AS VARCHAR)                                                      
FROM               
 DataIOFMLEvent_1666 EV                                                                                  
	INNER JOIN DataIOFMLLeave_1666 LVE    
		ON EV.EventID = LVE.EventID  
			AND LVE.mapJobID = @intJobID                                                        
	left join #ReportReasonListFinal RRLF
		on LVE.EventID = RRLF.EventID
			and LVE.PeriodID = RRLF.PeriodID
	left join #StatusReasonStatusListFinal SRSLF
		on LVE.EventID = SRSLF.EventID
			and LVE.PeriodID = SRSLF.PeriodID
	left join #StatusReasonProtectionTypeListFinal PTSLF
		on LVE.EventID = PTSLF.EventID
			and LVE.PeriodID = PTSLF.PeriodID
	LEFT JOIN DataIOFMLLeaveIntermittentAbsence_1666 LVEIMI     
		ON LVEIMI.EventID = LVE.EventID 
			AND LVEIMI.PeriodID  =LVE.PeriodID 
			AND LVEIMI.mapJobID = @intJobID --AND LVEIMI.BeginDate >= DATEADD(DAY,-365,GETDATE()) --PK Removed per Shawn 8/14 QC#202640        
	INNER JOIN DataIOFMLEmployee_1666 EM  
		ON EM.PartyID = EV.EmployeePartyID 
			AND EM.mapJobID = @intJobID                  
	LEFT JOIN #LeaveClassification LVECLS 
		ON LVECLS.ClassificationID = LVE.ClassificationID 
	LEFT JOIN #ReasonForLeave RSN 
		ON EV.ReasonForLeaveID = RSN.ID 
WHERE                                       
 EV.mapJobID = @intJobID                                                                                          
 AND NOT EXISTS (Select EventID FROM #ClosedList WHERE EventID= LVE.EventID)                                                                  
                                                                                             
SET @nDetailRecordCount=@@ROWCOUNT                                                              
                                                                                      
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                                
                      
drop table #ReportReasonList
drop table #ReportReasonListFinal
drop table #ClosedList
drop table #StatusReasonStatusListFinal
drop table #StatusReasonProtectionTypeListFinal
drop table #StatusReasonList
                      
                      
/******************************************************************                                                                                                          
  Add the Closed Leaves to keep track of how long we have reported them                      
*******************************************************************/                            
SET @varLogMsg = 'FMLA record Mapping'                                                                
                                  
INSERT INTO DataIOGenericFMLA_1666                                                                                
 (                                                                       
 [mapJobID],                                                                          
 [mapJobRunLogID],                                                                                               
 [mapDirectionFlag],                
 [mapSystemID],                                                                            
 [mapClientID],                                                                                        
 [mapRecordType],                                                                                               
 [KeyField1],                                                                                              
 [KeyField2],                             
 [KeyField3]                                                                                       
                                                                                   
                                                                           
)                 
                                                                   
(                      
SELECT DISTINCT                                                            
 @intJobID,                                             
 @intJobRunLogID,                                                                                               
 '0',                                                                                               
 @intSystemID,                                                                                              
 @intClientID,                                                                                               
 'ClosedLVE',                                                                                              
 CAST(EV.EventID AS VARCHAR),                                                 
 CAST(EV.EventID AS VARCHAR),                                                 
 CAST(EV.EventID AS VARCHAR)                                                
FROM                       
 DataIOFMLEvent_1666 EV                                                                                  
WHERE                                       
 EV.mapJobID = @intJobID                                                                                         
AND                       
 EV.OpenLeaveIndicatorCode ='C'                          
                                                                                        
)                                      
                                                                                             
                                                        
                                                                                      
 EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR                                     
                                                            
                                                            
/******************************************************************                                                            
  Trailer Record Mapping                                                            *******************************************************************/                   
                                                                 
Set @varLogMsg = 'Trailer Record Mapping'                                                              
                                                              
INSERT INTO DataIOGenericFMLA_1666                                                             
 (                                                              
 mapJobID,                    
 mapJobRunLogID,                  
 mapDirectionFlag,                                                              
 mapSystemID,                                                              
 mapClientID,                                                              
 mapRecordType,                                                              
 KeyField1,                                                              
 KeyField2,                                                              
 KeyField3,                                                              
 Field1,                                                              
 Field2                                                           )                          
                                                                                               
SELECT DISTINCT                                                              
 @intJobID,                                              
 @intJobRunLogID,                                                              
 '0',                                                              
 @intSystemID,                                                              
 @intClientID,                                                              
 'T',                                                  
 'T',                                                              
 'T',                                                              
 'T',                                                       
 'T',                 
 REPLACE(STR(@nDetailRecordCount,8), ' ','0')                                                          
                                                          
                                                               
 Exec sp_dp_LogDataProcessorState @intJobID,@intJobRunLogID,0,@varStoredProc,@varLogMsg                                                                                          
                                                                                            
END TRY                                                                                              
                             
BEGIN CATCH                                                                                              
 --Get the SP Name                                                   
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

go
dba.stagetodbo
go
