CREATE PROCEDURE [STAGE].[sp_VB_CustomTrackChange_BCInsourcing]    
(    
 @intClientID  as int,        
 @intJobID   as int,
 @intSystemID as int,        
 @intJobRunLogID  as int,        
 @intTestMode  as int,        
 @intAuditMode  as int,        
 @intTrackChanges as int           
)    
    
AS    
  
BEGIN  
/******************************************************************      
Purpose :  This SP will perform update Field17 for BCInsourcing VB Billing  
      
Returns : None      
      
Authors : Tanner Kibler 9/18/2015   
      
History :      
      
Notes :  QC #204069   
      
*******************************************************************/        
  
DECLARE @varStoredProc varchar(200)      
DECLARE @varLogMsg  varchar(500)   
DECLARE @varSPName  varchar(200)      
DECLARE @varMessage  varchar(200)    
  
SET @varStoredProc = 'sp_VB_CustomTrackChange_BCInsourcing'   
  
BEGIN TRY     
  
-- Set log message  
SET @varLogMsg = 'BCInsourcing Update Field17' 

update DataIOGenericVBBilling set Field17 = CASE WHEN Field16 = '0005428596' THEN 'PIEDMONT HEALTHCARE'
											WHEN Field16 = '0007256012' THEN 'UNIVERSITY OF KANSAS HOSPITAL'
											WHEN Field16 = '0007714517' THEN 'WATKINS & SHEPARD TRUCKING, INC.'
											WHEN Field16 = '0007832873' THEN 'MILBANK MANUFACTURING'
											WHEN Field16 = '0007854699' THEN 'OLATHE HEALTH SYSTEMS, INC.'
											WHEN Field16 = '0008020834' THEN 'KNAPHEIDE MANUFACTURING'
											WHEN Field16 = '0008074261' THEN 'EQUITY RESIDENTIAL'
											WHEN Field16 = '0008090738' THEN 'CPC LOGISTICS, INC'
											WHEN Field16 = '0008090840' THEN 'RURAL/METRO'
											WHEN Field16 = '0008224763' THEN 'SIMMONS FOODS, INC.'
											WHEN Field16 = '0008377459' THEN 'TEXAS ROADHOUSE'
											WHEN Field16 = '0008416573' THEN 'ENSIGN SERVICES, INC'
											WHEN Field16 = '0008443005' THEN 'MARSH SUPERMARKETS, LLC'
											WHEN Field16 = '0008550140' THEN 'BICKFORD SENIOR LIVING'
											WHEN Field16 = '0008580344' THEN 'COX MEDICAL'
											WHEN Field16 = '0008580385' THEN 'NATIONAL BEEF PACKING COMPANY LLC'
											WHEN Field16 = '0008655403' THEN 'SAINT MARY''S MEDICAL CENTER INC'
											WHEN Field16 = '0008660914' THEN 'SOUTHERN REGIONAL HEALTH SYSTEM'
											WHEN Field16 = '0008707482' THEN 'CHILDREN''S HEALTH SYSTEM'
											WHEN Field16 = '0008708087' THEN 'IMPEL MANAGEMENT'
											WHEN Field16 = '0008708177' THEN 'WOLF CREEK NUCLEAR OPERATING CORP'
											WHEN Field16 = '0008768649' THEN 'BENEFIT COMMUNICATION INSOURCING'
											WHEN Field16 = '0009027485' THEN 'PILLAR HOTELS AND RESORTS'
											WHEN Field16 = '0009048950' THEN 'NORTH AMERICAN HEALTHCARE'
											WHEN Field16 = '0009083454' THEN 'WATCO COMPANIES, LLC'
											WHEN Field16 = '0009087095' THEN 'WATHERFORD INTERNATIONAL, LTD'
											WHEN Field16 = '0009185706' THEN 'NORTON HEALTHCARE, INC'
											WHEN Field16 = '0009225486' THEN 'AFFORDABLE CARE'
											WHEN Field16 = '0009368294' THEN 'ISS FACILITY SERVICES'
											WHEN Field16 = '0009415159' THEN 'ASURION CORPORATION'
											WHEN Field16 = '0009480076' THEN 'LAYNE CHRISTENSEN COMPANY'
											WHEN Field16 = '0009482784' THEN 'GGNSC ADMINISTRATIVE SERVICES LLC'
											WHEN Field16 = '0009586261' THEN 'METHODIST HOSPITALS INCORPORATED'
											WHEN Field16 = '0009760621' THEN 'COX MEDICAL CENTER BRANSON'
											WHEN Field16 = '0009802267' THEN 'HARLAND CLARKE CORPORATION'
											WHEN Field16 = '0009928666' THEN 'FLEETPRIDE INCORPORATED'
											WHEN Field16 = '0009958649' THEN 'WELLSTAR HEALTH SYSTEM INCORPORATED'
											WHEN Field16 = '0009973370' THEN 'ACTIVISION BLIZZARD INCORPORATED'
											WHEN Field16 = '0010201722' THEN 'LINEAGE LOGISTICS LLC'
											WHEN Field16 = '0010263478' THEN 'STEAK N SHAKE'
											WHEN Field16 = '0010320347' THEN 'IGNITE RESTAURANT GROUP'
											WHEN Field16 = '0010335316' THEN 'KONICA MINOLTA BUSINESS SOLUTIONS U.S.A'
											WHEN Field16 = '36297' THEN 'LAYNE CHRISTENSEN'
										END
	where mapClientID = @intClientID
	and	  mapJobID = @intJobID
	and mapErrorCode is Null
  
-- Add to log  
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
  
      
END TRY      
BEGIN CATCH      
  
   -- Get the SP Name from the SysObjects Table      
   SELECT @varSPName = OBJECT_NAME(@@PROCID)      
      
   -- Store the Error Message in the var      
   SELECT @varMessage = ERROR_MESSAGE()      
      
   --This will Raise the Error with the SP Name :: Error Message Set Above      
   SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')      
      
 -- Add to log     
   EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0 ,0      
      
   RAISERROR(@varMessage, 16, 1)      
END CATCH;      
  
  
END  

go
dba.stagetodbo
go
