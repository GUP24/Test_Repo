create procedure stage.sp_TCS_JobLogic_VRS_T02          
(          
 @intClientID  as int,          
 @intJobID   as int,          
 @intSystemID  as int,          
 @intJobRunLogID  as int,          
 @intTestMode  as int,          
 @intAuditMode  as int,          
 @intTrackChanges as int          
)          
          
AS          
          
/******************************************************************          
Purpose : This Proc will run job-specific logic for the TCS feed for VRS          
          
Inputs : ClientID          
    JobID          
    TestMode          
    AuditMode          
    TrackChanges          
          
Returns : None          
          
Authors : Jay Buckley  05/25/2011          
          
History : Jeremy Gannaway 08/09/2013  QC# 181128        
    Jay Buckley 12/2/13 QC# 186543  
    Sean Mackin 18 June 2014	QC# 193301
    Jay Buckley 9/22/14 QC# 196727 - LTD PEG Logic breakout for PLAN1
    Jay Buckley 4/8/15 QC# 202260 - VLDP PEG Change for 001 12 - 60 months
          
Notes :          
          
*******************************************************************/          
          
DECLARE @intError  int          
DECLARE @varMessage  varchar(255)          
DECLARE @varSPName  varchar(50)          
          
DECLARE @varStoredProc varchar(200)          
DECLARE @varLogMsg  varchar(500)          
DECLARE @vcRegValue  varchar(255)          
DECLARE @runDate  datetime          
          
/*          
 DECLARE @intClientID  int          
 DECLARE @intJobID   int          
 DECLARE @intJobRunLogID  int          
 DECLARE @intTestMode  int          
 DECLARE @intAuditMode  int          
 DECLARE @intTrackChanges int          
          
 SET  @intClientID  = 20019          
 SET  @intJobID    = 1449          
 SET  @intJobRunLogID  = -1          
 SET  @intTestMode   = 1          
 SET  @intAuditMode  = 0          
 SET  @intTrackChanges = 0          
*/          
          
SET @varStoredProc = 'sp_TCS_JobLogic_VRS_T02'          
          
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
 SET @runDate = GetDate()          
END          
ELSE          
BEGIN          
 SET @runDate = CONVERT(datetime, @vcRegValue)          
END          
          
SET @vcRegValue = NULL          
          
IF @@ERROR != 0          
 BEGIN          
  SET  @intError = 1          
 GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
          
/******************************************************************          
  Update SSN to 9 digits          
*******************************************************************/          
/* Moved to Dynamic Mapping 9/24/2014 by Richard Collins
SET @varLogMsg = 'Update SSN - VSDP'          
          
UPDATE Demo          
          
Set EmployeeTaxpayerID =  Case          
  When LEN(d.field3) < 14          
---  REPLACE(STR(LEFT (d.Field3,9), 9), ' ', '0')          
---  '9' + LEFT (d.Field3,8)          
   then '9' + right('00000000' + left(d.Field3,8), 8)          
  When LEN(d.field3) >13          
   then '9' + SUBSTRING(d.field3,2, 8)          
 End          
          
FROM DataIOTCSDemo Demo          
          
 INNER JOIN DataIOGeneric D          
  ON Demo.mapJobID = D.mapJobID          
  AND Demo.EmployeeID = D.Field3          
WHERE Demo.mapJobID = @intJobID      
 and Demo.mapRecordType = 'VSDP'  
          
IF @@ERROR != 0          
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg   
*/
        
/***********************************/        
SET @varLogMsg = 'Update SSN - VLDP'          
/***********************************/        
         
UPDATE Demo          
          
Set EmployeeTaxpayerID = REPLACE(D5.Field3, 'V', '9')      
           
FROM DataIOTCSDemo Demo          
          
 INNER JOIN DataIOGeneric_5 D5        
  ON Demo.mapJobID = D5.mapJobID          
  AND Demo.EmployeeID = D5.Field3          
WHERE Demo.mapJobID = @intJobID          
  and Demo.mapRecordType = 'VLDP'      
          
IF @@ERROR != 0          
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
          
/******************************************************************          
  STD PEG Mapping          
*******************************************************************/          
SET @varLogMsg = 'Set PEG Mapping - VSDP'          
          
UPDATE Cov          
SET PolicyEligibilityGroupClass = Case          
 WHEN CONVERT(datetime, D.Field19) > '06/30/2009'          
  and CAST((DATEDIFF(DAY, D.Field19, CONVERT(varchar(10), GetDate(), 20)) / 30.4166666667) AS INT)          
      < 12   THEN '088'          
 WHEN CONVERT(datetime, D.Field19) > '06/30/2009'          
  and CAST((DATEDIFF(DAY, D.Field19, CONVERT(varchar(10), GetDate(), 20)) / 30.4166666667) AS INT)          
    Between 12 and 59 THEN '009'          
 WHEN CONVERT(datetime, D.Field19) > '06/30/2009'          
  and CAST((DATEDIFF(DAY, D.Field19, CONVERT(varchar(10), GetDate(), 20)) / 30.4166666667) AS INT)          
Between 60 and 119 THEN '010'          
 WHEN CONVERT(datetime, D.Field19) > '06/30/2009'          
  and CAST((DATEDIFF(DAY, D.Field19, CONVERT(varchar(10), GetDate(), 20)) / 30.4166666667) AS INT)          
    Between 120 and 179 THEN '011'          
 WHEN CONVERT(datetime, D.Field19) > '06/30/2009'          
  and CAST((DATEDIFF(DAY, D.Field19, CONVERT(varchar(10), GetDate(), 20)) / 30.4166666667) AS INT)          
    > 179    THEN '012'          
 WHEN ISNull(D.Field26,'0') < 60          
  THEN '001'          
 WHEN ISNull(D.Field26,'0') Between 60 and 119          
  THEN '002'          
 WHEN ISNull(D.Field26,'0') Between 120 and 179          
  THEN '003'          
 WHEN ISNull(D.Field26,'0') > 179          
  THEN '004'          
 END          
--- End 09/26/2012          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID        
 and Cov.mapRecordType = 'VSDP'          
  and Cov.Product = '0469'          
          
IF @@ERROR != 0          
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
        
/******************************************************************/        
SET @varLogMsg = 'Set PEG Mapping - VLDP'          
/******************************************************************/        
UPDATE Cov          
SET PolicyEligibilityGroupClass = Case          
/***** Removed use of Most Recent Hire Date (Field19) from VLDP PEG mappeing JBuckley 04/08/15
 WHEN CONVERT(datetime, D5.Field19) > '06/30/2009'          
  and CAST((DATEDIFF(DAY, D5.Field19, CONVERT(varchar(10), GetDate(), 20)) / 30.4166666667) AS INT)          
      < 12   THEN '088'          
 WHEN CONVERT(datetime, D5.Field19) > '06/30/2009'          
  and CAST((DATEDIFF(DAY, D5.Field19, CONVERT(varchar(10), GetDate(), 20)) / 30.4166666667) AS INT)          
    Between 12 and 59 THEN '009'          
 WHEN CONVERT(datetime, D5.Field19) > '06/30/2009'          
  and CAST((DATEDIFF(DAY, D5.Field19, CONVERT(varchar(10), GetDate(), 20)) / 30.4166666667) AS INT)          
Between 60 and 119 THEN '010'          
 WHEN CONVERT(datetime, D5.Field19) > '06/30/2009'          
  and CAST((DATEDIFF(DAY, D5.Field19, CONVERT(varchar(10), GetDate(), 20)) / 30.4166666667) AS INT)          
    Between 120 and 179 THEN '011'          
 WHEN CONVERT(datetime, D5.Field19) > '06/30/2009'          
  and CAST((DATEDIFF(DAY, D5.Field19, CONVERT(varchar(10), GetDate(), 20)) / 30.4166666667) AS INT)      
    > 179    THEN '012'   
	end of M.R.H.D. remove code*************/
 WHEN ISNull(D5.Field26,'0') < 12				--- added 4/8/15 JBuckley
  THEN '088'							--- added 4/8/15 JBuckley
/* WHEN ISNull(D5.Field26,'0') < 60        			changed 4/8/15  */
 WHEN ISNull(D5.Field26,'0') Between 12 and 59          	--- changed 4/8/15 JBuckley
  THEN '001' 
 WHEN ISNull(D5.Field26,'0') Between 60 and 119          
  THEN '002'          
 WHEN ISNull(D5.Field26,'0') Between 120 and 179          
  THEN '003'          
 WHEN ISNull(D5.Field26,'0') > 179          
  THEN '004'          
 END          
        
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric_5 D5        
  ON Cov.mapJobID = D5.mapJobID          
AND Cov.EmployeeID = D5.Field3          
WHERE Cov.mapJobID = @intJobID        
   and Cov.mapRecordType = 'VLDP'        
  and Cov.Product = '0469'          
          
IF @@ERROR != 0          
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
        
 /******************************************************************          
  Map Policy and Division for STD          
*******************************************************************/          
SET @varLogMsg = 'Map Policy and Division for STD - VSDP'          
          
UPDATE Cov          
SET Policy = car.STDPolicy,          
 Division = car.Division          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
 INNER JOIN carVRSTCSMapping Car          
  ON D.Field23 + LEFT(D.Field24, 3) = Car.AgencyNumber          
WHERE Cov.mapJobID = @intJobID         
  and Cov.mapRecordType = 'VSDP'        
 AND Cov.Product = '0469'          
 AND D.Field23 IN ('30511', '30512', '30513', '30514', '30515', '30516',          
  '30517', '30518', '30519', '30756')          
          
UPDATE Cov          
SET Policy = car.STDPolicy,          
 Division = car.Division          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
 INNER JOIN carVRSTCSMapping Car          
  ON D.Field23 = Car.AgencyNumber          
WHERE Cov.mapJobID = @intJobID        
   and Cov.mapRecordType = 'VSDP'        
 AND Cov.Product = '0469'          
 AND Policy is NULL          
          
UPDATE Cov          
SET Policy = '00588642',          
 Division = '0026'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID         
  and Cov.mapRecordType = 'VSDP'        
 AND Cov.Product = '0469'          
 AND D.Field23 IN ('30756')          
 AND Policy is NULL          
          
UPDATE Cov          
SET Policy = '00588691',          
 Division = '0999'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID         
  and Cov.mapRecordType = 'VSDP'        
 AND Cov.Product = '0469'          
 AND Policy is NULL         
        
IF @@ERROR != 0          
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
          
/******************************************************************/        
SET @varLogMsg = 'Map Policy and Division for STD - VLDP'          
/******************************************************************/        
UPDATE Cov          
SET Policy = CarVLDP.STDPolicy,          
 Division = CarVLDP.Division          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric_5 D5        
  ON Cov.mapJobID = D5.mapJobID          
  AND Cov.EmployeeID = D5.Field3          
 INNER JOIN carVRSTCSMapping_VLDP CarVLDP         
  ON D5.Field23 = CarVLDP.AgencyNumber          
WHERE Cov.mapJobID = @intJobID         
  and Cov.mapRecordType = 'VLDP'        
 AND Cov.Product = '0469'          
 AND Policy is NULL          
   
UPDATE Cov          
SET Policy = '00600175',          
 Division = '0999'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric_5 D5        
  ON Cov.mapJobID = D5.mapJobID          
  AND Cov.EmployeeID = D5.Field3          
WHERE Cov.mapJobID = @intJobID        
   and Cov.mapRecordType = 'VLDP'        
 AND Cov.Product = '0469'          
 AND Policy is NULL         
        
IF @@ERROR != 0          
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
        
 /******************************************************************          
  Map Policy and Division for LTD          
*******************************************************************/          
SET @varLogMsg = 'Map Policy and Division for LTD - VSDP'          
          
UPDATE Cov          
SET Policy = car.LTDPolicy,          
 Division = car.Division          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
 INNER JOIN carVRSTCSMapping Car          
  ON D.Field23 + LEFT(D.Field24, 3) = Car.AgencyNumber          
WHERE Cov.mapJobID = @intJobID      
   and Cov.mapRecordType = 'VSDP'        
 AND Cov.Product = '0477'          
 AND D.Field23 IN ('30511', '30512', '30513', '30514', '30515', '30516',          
  '30517', '30518', '30519', '30756')          
          
UPDATE Cov          
SET Policy = car.LTDPolicy,          
 Division = car.Division          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
 INNER JOIN carVRSTCSMapping Car          
  ON D.Field23 = Car.AgencyNumber          
WHERE Cov.mapJobID = @intJobID      
   and Cov.mapRecordType = 'VSDP'            
 AND Cov.Product = '0477'          
 AND Policy is NULL          
          
UPDATE Cov          
SET Policy = '00588642',          
 Division = '0026'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID      
   and Cov.mapRecordType = 'VSDP'            
 AND Cov.Product = '0477'          
 AND D.Field23 IN ('30756')          
 AND Policy is NULL          
          
UPDATE Cov          
SET Policy = '00588692',          
 Division = '0999'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID      
   and Cov.mapRecordType = 'VSDP'        
 AND Cov.Product = '0477'          
 AND Policy is NULL          
          
IF @@ERROR != 0          
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
      
/******************************************************************/        
SET @varLogMsg = 'Map Policy and Division for LTD - VLDP'       
/******************************************************************/        
          
UPDATE Cov          
SET Policy = CarVLDP.LTDPolicy,          
 Division = CarVLDP.Division          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric_5 D5      
  ON Cov.mapJobID = D5.mapJobID          
  AND Cov.EmployeeID = D5.Field3          
 INNER JOIN carVRSTCSMapping_VLDP CarVLDP      
  ON D5.Field23 = CarVLDP.AgencyNumber          
WHERE Cov.mapJobID = @intJobID      
   and Cov.mapRecordType = 'VLDP'                
 AND Cov.Product = '0477'          
 AND Policy is NULL          
          
UPDATE Cov          
SET Policy = '00600176',          
 Division = '0999'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric_5 D5      
  ON Cov.mapJobID = D5.mapJobID          
  AND Cov.EmployeeID = D5.Field3          
WHERE Cov.mapJobID = @intJobID       
 and Cov.mapRecordType = 'VLDP'            
 AND Cov.Product = '0477'          
 AND Policy is NULL          
          
IF @@ERROR != 0          
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg       
             
/******************************************************************          
  Map PEG for LTD          
*******************************************************************/          
SET @varLogMsg = 'Map PEG for LTD - VSDP'       
          
/*	Modification 9/22/2014 by Jay Buckley
UPDATE Cov          
SET PolicyEligibilityGroupClass = '001'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID          
 AND Cov.Product = '0477'      
  and Cov.mapRecordType = 'VSDP'      
 AND D.Field29 = 'PLAN1'          */
 
 /* New Code 9/22/2014 */
 UPDATE Cov          
 SET PolicyEligibilityGroupClass = '002'          
 FROM DataIOTCSCoverage Cov          
  INNER JOIN DataIOGeneric D          
   ON Cov.mapJobID = D.mapJobID          
   AND Cov.EmployeeID = D.Field3          
 WHERE Cov.mapJobID = @intJobID          
  AND Cov.Product = '0477'      
   and Cov.mapRecordType = 'VSDP'      
 AND D.Field29 = 'PLAN1' 
 AND Cov.Policy = '00588648'
 AND Cov.Division = '0004'
 
UPDATE Cov          
 SET PolicyEligibilityGroupClass = '001'          
 FROM DataIOTCSCoverage Cov          
  INNER JOIN DataIOGeneric D          
   ON Cov.mapJobID = D.mapJobID          
   AND Cov.EmployeeID = D.Field3          
 WHERE Cov.mapJobID = @intJobID          
  AND Cov.Product = '0477'      
   and Cov.mapRecordType = 'VSDP'      
 AND D.Field29 = 'PLAN1' 
 AND (Cov.Policy <> '00588648' or
 	(Cov.Policy = '00588648'  
 		AND Cov.Division <> '0004'))
/* End new code			*/

UPDATE Cov          
SET PolicyEligibilityGroupClass = '005'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID          
 AND Cov.Product = '0477'      
   and Cov.mapRecordType = 'VSDP'      
 AND D.Field29 = 'PLAN2'           
 AND Cov.Policy IN ('00588642','00588643','00588644','00588646','00588647','00588692')          
           
UPDATE Cov          
SET PolicyEligibilityGroupClass = '011'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID          
 AND Cov.Product = '0477'      
  and Cov.mapRecordType = 'VSDP'      
 AND D.Field29 = 'PLAN2'           
 AND Cov.Policy IN ('00588648')          
 AND           
 (CONVERT(int, Cov.Division) BETWEEN 1 AND 3          
  OR          
  CONVERT(int, Cov.Division) BETWEEN 5 AND 113)          
          
UPDATE Cov          
SET PolicyEligibilityGroupClass = '006'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID          
 AND Cov.Product = '0477'      
    and Cov.mapRecordType = 'VSDP'      
 AND D.Field29 = 'PLAN2'           
 AND Cov.Policy IN ('00588645')          
          
UPDATE Cov          
SET PolicyEligibilityGroupClass = '015'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID          
 AND Cov.Product = '0477'      
  and Cov.mapRecordType = 'VSDP'      
 AND D.Field29 = 'PLAN2'           
 AND Cov.Policy IN ('00588648')          
 AND Cov.Division = '0004'          
           
UPDATE Cov          
SET PolicyEligibilityGroupClass = '009'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID          
 AND Cov.Product = '0477'      
  and Cov.mapRecordType = 'VSDP'      
 AND D.Field29 = 'HYBRID'           
 AND Cov.Policy IN ('00588642','00588643','00588644','00588646','00588647','00588692')          
          
UPDATE Cov          
SET PolicyEligibilityGroupClass = '019'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID          
 AND Cov.Product = '0477'      
  and Cov.mapRecordType = 'VSDP'          
 AND D.Field29 = 'HYBRID'           
 AND Cov.Policy IN ('00588648')          
 AND           
 (CONVERT(int, Cov.Division) BETWEEN 1 AND 3          
  OR          
  CONVERT(int, Cov.Division) BETWEEN 5 AND 113)          
          
UPDATE Cov          
SET PolicyEligibilityGroupClass = '010'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID          
 AND Cov.Product = '0477'      
  and Cov.mapRecordType = 'VSDP'         
 AND D.Field29 = 'HYBRID'        
 AND Cov.Policy IN ('00588645')          
          
UPDATE Cov          
SET PolicyEligibilityGroupClass = '023'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric D          
  ON Cov.mapJobID = D.mapJobID          
  AND Cov.EmployeeID = D.Field3          
WHERE Cov.mapJobID = @intJobID          
 AND Cov.Product = '0477'      
  and Cov.mapRecordType = 'VSDP'      
 AND D.Field29 = 'HYBRID'           
 AND Cov.Policy IN ('00588648')          
 AND Cov.Division = '0004'          
          
IF @@ERROR != 0   BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
      
/******************************************************************/        
SET @varLogMsg = 'Map PEG for LTD - VLDP'       
/******************************************************************/        
          
UPDATE Cov 
SET PolicyEligibilityGroupClass = '001'          
FROM DataIOTCSCoverage Cov          
 INNER JOIN DataIOGeneric_5 D5      
  ON Cov.mapJobID = D5.mapJobID          
  AND Cov.EmployeeID = D5.Field3          
WHERE Cov.mapJobID = @intJobID          
 AND Cov.Product = '0477'      
  and Cov.mapRecordType = 'VLDP'      
          
IF @@ERROR != 0   BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg      
          
/******************************************************************          
  Update Trailer Counts          
*******************************************************************/          
SET @varLogMsg = 'Update Trailer Counts'          
          
EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID          
          
IF @@ERROR != 0          
 BEGIN          
  SET  @intError = 1          
  GOTO  ERRORHANDLER          
 END          
          
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg          
          
RETURN          
          
ERRORHANDLER:          
 --Get the SP Name          
SELECT @varSPName = OBJECT_NAME(@@PROCID)


          
 -- Store the Error Message in the var          
 SELECT @varMessage =          
  CASE @intError          
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'          
   ELSE 'General Error at ' + Cast(@intError as varchar)          
  END          
          
 --This will Raise the Error with the SP Name :: Error Message Set Above          
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')          
          
 /*************************************************************************          
  Log Error and Conclude Job Logging to mapDataProcessorMonitor          
 *************************************************************************/          
 EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, 'Error', @varMessage, 0, 0          
          
          
 RAISERROR(@varMessage, 16, 1)          
          
 RETURN

go
dba.stagetodbo
go
