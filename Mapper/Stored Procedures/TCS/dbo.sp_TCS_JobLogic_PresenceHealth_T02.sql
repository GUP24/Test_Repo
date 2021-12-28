CREATE PROCEDURE stage.sp_TCS_JobLogic_PresenceHealth_T02 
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
Purpose : This Proc will run job-specific logic for the TCS feed for PresenceHealth                                                                  
                                                                  
Inputs  :   ClientID                                                                  
   JobID                                                                  
   TestMode                                                                  
   AuditMode                                                                  
   TrackChanges                                                                  
                                                                    
Returns :   None                                                                  
                                                                  
Authors : Jay Buckley   10/17/2013                                                                  
                                                                  
History:   Jay Buckley 05/14/15 QC #202218 removed SI Coverage record creation.  

	   Gopala 	4/8/2016 QC #205473 so if the client passes a single 0 we will populate the earnings field 
	   		on the coverage record with 00000000 to zero fill the field.
                                                                  
Notes:                                                                    
                                                                  
*******************************************************************/                                                                  
                                                                  
DECLARE @intError    int                                                                  
DECLARE @varMessage    varchar(255)                                                                  
DECLARE @varSPName    varchar(50)                                                                  
                                                                  
DECLARE @varStoredProc   varchar(200)                                                                  
DECLARE @varLogMsg    varchar(500)                                                                  
DECLARE @vcRegValue    varchar(255)                                                                  
DECLARE @runDate    datetime                                         
                                                              
/*                                                                  
 DECLARE @intClientID  int                                                                  
 DECLARE @intJobID   int                                                               
 DECLARE @intJobRunLogID  int                                                                  
 DECLARE @intTestMode  int                                                                  
 DECLARE @intAuditMode  int                                                                  
 DECLARE @intTrackChanges int                                 
                                                                  
 SET  @intClientID  = 20036                                                                  
 SET  @intJobID    = 1708                                                                  
 SET  @intJobRunLogID  = -1                                                              
 SET  @intTestMode   = 1                                
 SET  @intAuditMode  = 0                                                                  
 SET  @intTrackChanges = 0                                                                  
*/                                                                  
                                                           
                                                                  
SET @varStoredProc = 'sp_TCS_JobLogic_PresenceHealth_T02'                                                                  
                                                                  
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
                      
/*****************************************************************************                              
 TCS Mapping - Update Demo when Sick Pay Hours is NULL                           
******************************************************************************/                              
SET @varLogMsg = 'TCS Mapping - Update DEMO w/Sick Pay Hours'                                      
                          
UPDATE Demo                           
                               
SET SickPayHours = '000000'        
                          
FROM DataIOTCSDemo Demo            
                                 
WHERE Demo.mapJobID = @intJobID and                        
 SickPayHours is NULL                        
                                        
IF @@ERROR != 0                       
 BEGIN                                
  SET  @intError = 1                                
  GOTO  ERRORHANDLER                                
 END                                
                          
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
                         
/*****************************************************************************                              
 TCS Mapping - STD/LTD/DBL and TDI Coverage Record Mapping                              
******************************************************************************/                              
SET @varLogMsg = 'TCS Mapping - STD/LTD/DBL/TDI Coverage Record Mapping'      
      
Declare @myJobID int      
Declare @EEID VARCHAR(20)      
      
/************************** removed by Jay Buckley 5/14/15 QC #
Declare @SIPROD VARCHAR(4)      
Declare @SIPOL VARCHAR(8)      
Declare @SIDIV VARCHAR(4)      
Declare @SIPEG VARCHAR(3)      
Declare @SICH VARCHAR(2)      
Declare @SIEFFDT VARCHAR(10)      
Declare @SITRMDT VARCHAR(10)      
Declare @SIEARN VARCHAR(8)      
Declare @SIEARNTYP VARCHAR(3)      
Declare @SITAXPERC VARCHAR(6)      
******************/
      
Declare @FIPROD VARCHAR(4)      
Declare @FIPOL VARCHAR(8)      
Declare @FIDIV VARCHAR(4)      
Declare @FIPEG VARCHAR(3)      
Declare @FICH VARCHAR(2)      
Declare @FIEFFDT VARCHAR(10)      
Declare @FITRMDT VARCHAR(10)      
Declare @FIEARN VARCHAR(8)      
Declare @FIEARNTYP VARCHAR(3)      
Declare @FITAXPERC VARCHAR(6)      
      
Declare @FLPROD VARCHAR(4)      
Declare @FLPOL VARCHAR(8)      
Declare @FLDIV VARCHAR(4)      
Declare @FLPEG VARCHAR(3)      
Declare @FLCH VARCHAR(2)      
Declare @FLEFFDT VARCHAR(10)      
Declare @FLTRMDT VARCHAR(10)      
Declare @FLEARN VARCHAR(8)      
Declare @FLEARNTYP VARCHAR(3)      
Declare @FLTAXPERC VARCHAR(6)      
      
Declare DemoCSR CURSOR READ_ONLY for      
      
/********* Changed Jay Buckley
Select mapJobID,      
 Field3,      
 (0469)      
Field28,      
Field29,      
Field30,      
Field31,      
Field32,      
Field33,      
Field34,      
Field35,      
Field36,      
Field37,      
 (0031)   
Field38,      
Field39,      
Field40,      
Field41,      
Field42,      
Field43,      
Field44,      
Field45,      
Field46,      
Field47,      
 (0015)     
Field48,      
Field49,      
Field50,      
Field51,      
Field52,      
Field53,      
Field54,      
Field55,      
Field56,      
Field57      
      
From DataIOGeneric_5      
Where mapJobID = @intJobID  
***************/

Select mapJobID,      
 Field2,      
/* (0031)*/      
Field23,      
Field24,      
Field25,      
Field26,      
Field27,      
Field28,      
Field29,      
Field30,      
Field31,      
Field32,      
/* (0015)*/      
Field33,      
Field34,      
Field35,      
Field36,      
Field37,      
Field38,      
Field39,      
Field40,      
Field41,      
Field42      
      
From DataIOGeneric_5      
Where mapJobID = @intJobID     
      
Open DemoCSR      
FETCH Next from DemoCSR into @myJobID, @EEID,       
/****** Removed by Jay Buckley 5/15/15 QC #
@SIPROD, @SIPOL, @SIDIV, @SIPEG, @SICH, @SIEFFDT, @SITRMDT, @SIEARN, @SIEARNTYP, @SITAXPERC,      
**************/
@FIPROD, @FIPOL, @FIDIV, @FIPEG, @FICH, @FIEFFDT, @FITRMDT, @FIEARN, @FIEARNTYP, @FITAXPERC,      
@FLPROD, @FLPOL, @FLDIV, @FLPEG, @FLCH, @FLEFFDT, @FLTRMDT, @FLEARN, @FLEARNTYP, @FLTAXPERC      
      
      
WHILE @@FETCH_STATUS=0      
Begin      
      
/********** Removed by Jay Buckley 5/14/15 QC#
If @SIPROD is not NULL      
 INSERT INTO DataIOTCSCoverage                                                
(mapJobID      
,mapJobRunLogID      
,mapDirectionFlag      
,mapSystemID                                                    
,mapClientID                                                    
,RecordType                                                          
,CustomerNumber                                                          
,EmployeeID                             
,Product                                                          
,Policy                                                          
,Division                                                          
,PolicyEligibilityGroupClass                                                          
,Choice                               
,EffectiveDateofEmployeeCoverage                                                         
,CoverageTerminationDate               
,Earnings                                                          
,EarningsPeriod                                                          
,EmployeePostTaxContribution)      
      
Values (@intJobID, @intJobRunLogID, 0, @intSystemID, @intClientID,      
 '03', '330949246', @EEID                         
  ,@SIPROD, @SIPOL, @SIDIV, @SIPEG, @SICH, @SIEFFDT, @SITRMDT, @SIEARN, @SIEARNTYP, @SITAXPERC)      
*************/
      
If @FIPROD is not NULL      
 INSERT INTO DataIOTCSCoverage                                                
(mapJobID      
,mapJobRunLogID      
,mapDirectionFlag      
,mapSystemID                                                    
,mapClientID                                                    
,RecordType                                                       
,CustomerNumber                                                          
,EmployeeID                             
,Product                                                          
,Policy                                                          
,Division                                                          
,PolicyEligibilityGroupClass                                                          
,Choice                               
,EffectiveDateofEmployeeCoverage                                                         
,CoverageTerminationDate                                                        
,Earnings                                                          
,EarningsPeriod                                                          
,EmployeePostTaxContribution)      
      
Values (@intJobID, @intJobRunLogID, 0, @intSystemID, @intClientID,      
 '03', '330949246', @EEID                         
  ,@FIPROD, @FIPOL, @FIDIV, @FIPEG, @FICH, @FIEFFDT, @FITRMDT, @FIEARN, @FIEARNTYP, @FITAXPERC)      
      
If @FLPROD is not NULL      
 INSERT INTO DataIOTCSCoverage                                                
(mapJobID      
,mapJobRunLogID      
,mapDirectionFlag      
,mapSystemID                                                    
,mapClientID                                                    
,RecordType                                                          
,CustomerNumber                                                          
,EmployeeID                             
,Product                                                          
,Policy                                                          
,Division                                                          
,PolicyEligibilityGroupClass                                                          
,Choice                               
,EffectiveDateofEmployeeCoverage                                                         
,CoverageTerminationDate                                                        
,Earnings                                                          
,EarningsPeriod                                                          
,EmployeePostTaxContribution)      
      
Values (@intJobID, @intJobRunLogID, 0, @intSystemID, @intClientID,      
 '03', '330949246', @EEID                         
  ,@FLPROD, @FLPOL, @FLDIV, @FLPEG, @FLCH, @FLEFFDT, @FLTRMDT, @FLEARN, @FLEARNTYP, @FLTAXPERC)      
      
FETCH Next from DemoCSR into @myJobID, @EEID, 
/********** Removed by Jay Buckley 5/14/15 QC#
@SIPROD, @SIPOL, @SIDIV, @SIPEG, @SICH, @SIEFFDT, @SITRMDT, @SIEARN, @SIEARNTYP, @SITAXPERC,      
******************/
@FIPROD, @FIPOL, @FIDIV, @FIPEG, @FICH, @FIEFFDT, @FITRMDT, @FIEARN, @FIEARNTYP, @FITAXPERC,      
@FLPROD, @FLPOL, @FLDIV, @FLPEG, @FLCH, @FLEFFDT, @FLTRMDT, @FLEARN, @FLEARNTYP, @FLTAXPERC      
      
END      
CLOSE DemoCSR      
DEALLOCATE DemoCSR      

/*****************************************************************************                              
 TCS Mapping - Update Coverage records for blank Division, PEG or Choice                          
******************************************************************************/                              
SET @varLogMsg = 'TCS Mapping - Update Coverage record witjh defaults'                                      
           
UPDATE Cov                           
SET Division = '0999'        
FROM DataIOTCSCoverage Cov                               
WHERE Cov.mapJobID = @intJobID
   and Division is NULL
   
UPDATE Cov                           
SET PolicyEligibilityGroupClass = '099'        
FROM DataIOTCSCoverage Cov                               
WHERE Cov.mapJobID = @intJobID
   and PolicyEligibilityGroupClass is NULL   

UPDATE Cov                           
SET Choice = '09'        
FROM DataIOTCSCoverage Cov                               
WHERE Cov.mapJobID = @intJobID
   and Choice is NULL 
   
UPDATE Cov                    --QC #205473       
SET Earnings = '00000000'        
FROM DataIOTCSCoverage Cov                               
WHERE Cov.mapJobID = @intJobID
   and Earnings = '0'
      
/*****************************************************************************                              
 TCS Mapping - Update FMLA2 HRSWRKEDLST12 & REPORT GRP                           
******************************************************************************/                              
SET @varLogMsg = 'TCS Mapping - Update FMLA2 HRSWRKED - REPORT GRP'                                      
           
UPDATE FMLA2                           
                               
SET HoursWorkedInPast12Months = '125000'        
                          
FROM DataIOTCSFMLA2 FMLA2                               
                                 
WHERE FMLA2.mapJobID = @intJobID
--- and (HoursWorkedInPast12Months is NULL      
--- or HoursWorkedInPast12Months = '0')      
               
UPDATE FMLA2                           
                               
SET ReportingGroup = '099999'        
                          
FROM DataIOTCSFMLA2 FMLA2                               
                                 
WHERE FMLA2.mapJobID = @intJobID and                        
 ReportingGroup is NULL      
                                         
IF @@ERROR != 0                                 
 BEGIN                                
  SET  @intError = 1                                
  GOTO  ERRORHANDLER                                
 END                                
                          
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg        
    
/*****************************************************************************                  
 Update Trailer Record Counts        
******************************************************************************/              

-- Error out any record without Customer Number so the total counts match up.
UPDATE Coverage
		Set mapErrorCode = 99
	FROM DataIOTCSCoverage Coverage
	WHERE Coverage.mapJobID = @intJobID
		AND Coverage.mapDirectionFlag = 0
		AND Coverage.CustomerNumber is NULL 
             
SET @varLogMsg = 'Update Trailer Record Counts'           
EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID         
EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR         
                  
RETURN                  
    
/*****************************************************************************/                  
                                                                  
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
