CREATE PROCEDURE stage.[sp_JobLogic_Colorado_PERA_S01_Unum_ESO_Pending_EOI_V2]                      
        (                        
          @intEmployersID  as int,                         
          @intJobsID    as int,                        
          @intLogLoadID  as int,                        
          @intTestMode  as int,                        
          @intAuditMode  as int,                        
          @intTrackChanges  as int                        
        )                        


AS    


/******************************************************************                            
Purpose : This Proc will run Job specific logic for the Pending EOI Data Feed from CoPERA to ESO                             

Inputs  :   EmployersID                            
   JobID                            
   LoadLogID                            
   TestMode                            
   AuditMode                            
   TrackChanges                            

Returns :   None                            

Authors : Jason Carden   05/20/2005 Created                            

History: Richard W Collins  05/23/2005 Modified                            
   Continued work on developing this interface.                            

   Richard W Collins  05/02/2006 Modified                            
   Updated to use DP.NET                            

   Richard W Collins  05/02/2006 Modified TD #1424 (BAEDI) and ITG #38250                            
   Corrected bug in Age Logic                            

   Richard W Collins  07/24/2006 Modified TD #922 (BAEDI) and ITG #39198                            
   Removed call to ZeroPad                            

   Bobby Viall    09/08/2010 Modified QC #100108 (Business_Applications_qc)                            
   Changed calls to CalcAge to CalcAge                            

   Patrick Killalea 02/27/2013 Modified                          
   Updated Life Volume Table due to 2013 rate change QC #174093                            
   Updated Date Anniversary to 4/1 QC #175395                            
   Modified age calculations to use CalcAge function effective 04/05/2013                       

   Patrick Killalea 09/17/2013                  
   Added - Update Action Code when EEVoluntaryLifeAmttobeUnderwritten increases QC#182124                  

   Richard Collins 04/11/2014 - QC #191592                
   Added - Error out records who EEVoluntaryLifeRequestedVolume changes AND does not INCREASE                

   Patrick Killalea 05/29/2014 - QC #192615              
   Modified previous update (QC #191592) to error out records whos EEVoluntaryLifeAmttobeUnderwritten changes AND does not INCREASE               
 instead of using EEVoluntaryLifeRequestedVolume per updated ISD            
   Error records If EEVoluntaryLifeCurrentVolume = EEVoluntaryLifeRequestedVolume per ISD Version 2014.02      

   Tanner Kibler 09/02/2015 -  QC 204333    
   Modified Life Volume table, with new volume amounts within the 0 - 39 age range.    


   Richard W Collins - QC #205007
   Added Job Run Date - Fix Location #1
   Added logic to fix Anniversary Date - Fix Location #2

   Richard W Collins - QC #205962  7/22/2016
   Update volume amounts in volume table variable



Notes:                              

Sample:                            

DECLARE @intEmployersID  int                            
DECLARE @intJobsID   int                            
DECLARE @intLogLoadID  int                            
DECLARE @intTestMode  int                            
DECLARE @intAuditMode  int                            
DECLARE @intTrackChanges int                            

SET  @intEmployersID  = 68                            
SET  @intJobsID    = 694                            
SET  @intLogLoadID   = -1                            
SET  @intTestMode   = 1                            
SET  @intAuditMode  = 0                            
SET  @intTrackChanges = 0                            


EXEC  [dbo].[sp_JobLogic_Colorado_PERA_S01_Unum_ESO_Pending_EOI] @intEmployersID,                             
                 @intJobsID,                  
                 @intLogLoadID,                            
                 @intTestMode,                            
                 @intAuditMode,                            
                 @intTrackChanges                            
*******************************************************************/                            

DECLARE @intError    int                      
DECLARE @varMessage    varchar(255)                      
DECLARE @varSPName      varchar(200)                      
DECLARE @varStoredProc   varchar(200)                      
DECLARE @varLogMsg    varchar(200)                      
DECLARE @vcRegValue   varchar(255)
DECLARE @runDate as datetime

/*                      
 DECLARE @intEmployersID  int                      
 DECLARE @intJobsID   int                      
 DECLARE @intLogLoadID  int                      
 DECLARE @intTestMode  int                      
 DECLARE @intAuditMode  int                      
 DECLARE @intTrackChanges int                      

 SET  @intEmployersID  = 68                      
 SET  @intJobsID    = 694                      
 SET  @intLogLoadID   = -1                      
 SET  @intTestMode   = 1                      
 SET  @intAuditMode  = 0                    
 SET  @intTrackChanges = 0                      
*/                      


SET NOCOUNT ON                      

SELECT @varSPName = OBJECT_NAME(@@PROCID)   




SET @varStoredProc = @varSPName


/******************************************************************  
  QC #205007
  Fix Location #1
  Set Run Date  
*******************************************************************/  
SET @varLogMsg = 'Set Run Date'  



EXEC sp_mapGetDBRegValue      @intEmployersID,  
                              @intJobsID,  
                             'JobRunDate',  
                              @vcRegValue OUTPUT  

IF (@vcRegValue IS NULL OR ISDATE(@vcRegValue) = 0)  
BEGIN  
 SET @runDate = GETDATE()  
END  
ELSE  
BEGIN  
 SET @runDate = CONVERT(datetime, @vcRegValue)  
END  

SELECT @varLogMsg = @varLogMsg + ' - ' + CONVERT(VARCHAR, @runDate, 120)  
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg  

/******************************************************************  
  End QC #205007
  Fix Location #1

*******************************************************************/  



/*************************************************************************                      
CLIENT SPECIFIC TABLES                      
Move the information to the CLIENT SPECIFIC TABLES                      
*************************************************************************/                      
SET @varLogMsg = 'Dynamic Mapping'                      

EXEC sp_br_DynamicMapping @intEmployersID,                       
       @intJobsID,                       
       @intLogLoadID,                       
       1                                       
IF @@ERROR != 0                       
 BEGIN                      
  SET  @intError = 10                      
  GOTO  ERRORHANDLER                      
 END                      

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                      


/*************************************************************************                      
  Additional Mapping (if any)                      
*************************************************************************/                      


/*************************************************************************                            
 UPDATE EEVoluntaryLifeCurrentVolume                             
**************************************************************************/                            
UPDATE DO                            
SET  DO.[EEVoluntaryLifeCurrentVolume]  = PC.[Volume],                            
  DO.[OptionBAFFCode]     = OPT.[EmployerKey]                            
FROM DataOutPERAC06UnumESO DO                            
JOIN  PersonCoverage50  AS PC                            
  ON  PC.[mapJobsID]  =  DO.[mapJobsID]       
  AND PC.[PersonsID]  =  DO.[PersonsID]                            
JOIN  camProducts AS PROD                            
  ON  PROD.[EmployersID]  =  PC.[EmployersID]                            
  AND PROD.[ProductsID]  = PC.[ProductsID]                            
  AND PROD.[EmployerKey] = '14'                            
JOIN  camOptions AS OPT                            
  ON  OPT.[EmployersID]  =  PC.[EmployersID]                            
  AND OPT.[ProductsID]  = PC.[ProductsID]                            
  AND OPT.[OptionsID]  =  PC.[OptionsID]                            
  AND OPT.[OptOutFlag] =  0                            
WHERE DO.[mapJobsID]    =  @intJobsID                            
AND  DO.[ErrorFlag] IS NULL           
and PC.CoverageEndDate is null        
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'UPDATE EEVoluntaryLifeCurrentVolume', 1, -1, @@ERROR                            

/*************************************************************************                            
 Option BAFF Code                             
**************************************************************************/                            
UPDATE DO                           
SET  DO.[OptionBAFFCode]     = OPT.[EmployerKey]                            
FROM DataOutPERAC06UnumESO DO                            
JOIN  PendingPersCoverage50  AS PPC                            
  ON  PPC.[mapJobsID]  =  DO.[mapJobsID]                            
  AND PPC.[PersonsID]  =  DO.[PersonsID]                            
JOIN  camProducts AS PROD                            
  ON  PROD.[EmployersID]  =  PPC.[EmployersID]                            
  AND PROD.[ProductsID]  = PPC.[ProductsID]                            
  AND PROD.[EmployerKey] = '14'                            
JOIN  camOptions AS OPT                            
  ON  OPT.[EmployersID]  =  PPC.[EmployersID]                            
  AND OPT.[ProductsID]  = PPC.[ProductsID]                            
  AND OPT.[OptionsID]  =  PPC.[OptionsID]                            
  AND OPT.[OptOutFlag] =  0                            
WHERE DO.[mapJobsID]    =  @intJobsID                            
AND  DO.[ErrorFlag] IS NULL                            
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'UPDATE OptionBAFFCode', 1, -1, @@ERROR                            

/*************************************************************************                            
Populate with Pending Life Volume                            
**************************************************************************/                            
SET @varLogMsg = 'CoPERA S01 Custom Logic'                            


-- Get the anniversary date.                      
DECLARE @dteAnniversary as datetime                      

-- QC #205007
-- Fix Location #2
-- Commented out lines below
-- Added @rundate instead of getdate()

--IF(Month(getdate()) >=4)                      
SET @dteAnniversary = Cast('04/01/' + LTRIM(RTRIM(Cast(Year(@rundate) as varchar))) as datetime)                      

--ELSE                      
-- SET @dteAnniversary = Cast('04/01/' + LTRIM(RTRIM(Cast(Year(GetDate())-1 as varchar))) as datetime)                      

-- END QC #205007


SET @varLogMsg = @varLogMsg + 'Get ' + CAST(@dteAnniversary as varchar)

-- Create a table to hold life Volumes                            
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Get @dteAnniversary', 1, -1, @@ERROR                            

DECLARE @tblLifeVol table(                            
   minAge int,                            
   maxAge int,                            
   OptionID varchar(2),                            
   Vol int)                            

-- Populate Life Volume Table         
-- Updated per QC 205962  

/* lsh 2/7/17 - QC #207183 - Replaced insert into @tblLifeVol of hard-coded values with values
from PERAC04Volume table */


INSERT Into @tblLifeVol (minAge, maxAge, OptionID, Vol)   
select MinAge, MaxAge, OptionBAFFCode, LifeVolume
from PERAC04Volume
where productbaffcode = 14
                         
--SELECT 0,24,'1',100000 union all                            
--SELECT 0,24,'2',200000 union all                            
--SELECT 0,24,'3',300000 union all                            
--SELECT 0,24,'4',400000 union all                            
--/*  QC 205962   */
--SELECT  25,29,'1',95000 union all                            
--SELECT  25,29,'2',190000 union all                            
--SELECT  25,29,'3',285000 union all                            
--SELECT  25,29,'4',380000 union all                            
--SELECT 30,34,'1',85000 union all                            
--SELECT 30,34,'2',170000 union all                            
--SELECT 30,34,'3',225000 union all                            
--SELECT 30,34,'4',340000 union all                       
--SELECT 35,39,'1',70000 union all                            
--SELECT 35,39,'2',140000 union all                            
--SELECT 35,39,'3',210000 union all                            
--SELECT 35,39,'4',280000 union all                            
--SELECT 40,44,'1',40000 union all                            
--SELECT 40,44,'2',80000 union all                            
--SELECT 40,44,'3',120000 union all                            
--SELECT 40,44,'4',160000 union all                            
--SELECT 45,49,'1',30000 union all                            
--SELECT 45,49,'2',60000 union all                            
--SELECT 45,49,'3',90000 union all                            
--SELECT 45,49,'4',120000 union all                            
--/*  QC 205962  END  */
--SELECT 50,54,'1',20000 union all                            
--SELECT 50,54,'2',40000 union all                            
--SELECT 50,54,'3',60000 union all                            
--SELECT 50,54,'4',80000 union all                            
--SELECT 55,59,'1',15000 union all                            
--SELECT 55,59,'2',30000 union all                            
--SELECT 55,59,'3',45000 union all                            
--SELECT 55,59,'4',60000 union all                            
--SELECT 60,64,'1',7500 union all                            
--SELECT 60,64,'2',15000 union all                            
--SELECT 60,64,'3',22500 union all                            
--SELECT 60,64,'4',30000 union all                            
--SELECT 65,69,'1',5000 union all                            
--SELECT 65,69,'2',10000 union all                            
--SELECT 65,69,'3',15000 union all                            
--SELECT 65,69,'4',20000 union all                            
--SELECT 70,74,'1',3500 union all                            
--SELECT 70,74,'2',7000 union all                            
--SELECT 70,74,'3',10500 union all                            
--SELECT 70,74,'4',14000 union all                             
--SELECT 75,79,'1',2500 union all                            
--SELECT 75,79,'2',5000 union all                            
--SELECT 75,79,'3',7500 union all                            
--SELECT 75,79,'4',10000 union all                            
--SELECT 80,84,'1',2250 union all                            
--SELECT 80,84,'2',4500 union all                            
--SELECT 80,84,'3',6750 union all                            
--SELECT 80,84,'4',9000 union all                            
--SELECT 85,89,'1',1875 union all                            
--SELECT 85,89,'2',3750 union all                            
--SELECT 85,89,'3',5625 union all                            
--SELECT 85,89,'4',7500 union all                            
--SELECT 90,94,'1',1875 union all                            
--SELECT 90,94,'2',3750 union all                            
--SELECT 90,94,'3',5625 union all                            
--SELECT 90,94,'4',7500 union all                            
--SELECT 95,300,'1',1750 union all                            
--SELECT 95,300,'2',3500 union all                            
--SELECT 95,300,'3',5250 union all                            
--SELECT 95,300,'4',7000                             
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Populate @tblLifeVol', 1, -1, @@ERROR                            


-- Update the DataOutPERAC06UnumESO table field EEVoluntaryLifeCurrentVolume                      
UPDATE DO                      
SET  DO.[EEVoluntaryLifeCurrentVolume] =  t.[Vol],
     DO.[CoverageLevelBAFFCode] = dbo.CalcAge(DO.[EEBirthDate],@dteAnniversary)
FROM DataOutPERAC06UnumESO   DO                      
JOIN PersonCoverage50 PC  ON DO.[mapJobsID]              =  PC.[mapJobsID]                      
         AND DO.[PersonsID]             =  PC.[PersonsID]                      
JOIN @tblLifeVol t     ON  Cast(DO.[EEVoluntaryLifeCurrentVolume] as decimal(18,2)) =  Cast(t.[OptionID] as decimal(18,2))                      
WHERE DO.[mapJobsID] = @intJobsID                      
AND  t.[MinAge] <= dbo.CalcAge(DO.[EEBirthDate],@dteAnniversary)                      
AND  t.[MaxAge] >= dbo.CalcAge(DO.[EEBirthDate],@dteAnniversary)                      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update the DataOutPERAC06UnumESO table field EEVoluntaryLifeCurrentVolume', 1, -1, @@ERROR                      

-- Update the DataOutPERAC06UnumESO table field EEVoluntaryLifeRequestedVolume                      
UPDATE DO                      
SET  DO.[EEVoluntaryLifeRequestedVolume] = t.[Vol],
     DO.[CoverageLevelBAFFCode] = dbo.CalcAge(DO.[EEBirthDate],@dteAnniversary)                      
FROM DataOutPERAC06UnumESO   DO                      
JOIN PendingPersCoverage50 PPC  ON DO.[mapJobsID]   = PPC.[mapJobsID]                      
         AND DO.[PersonsID]   = PPC.[PersonsID]                      
JOIN @tblLifeVol t     ON  DO.[OptionBAFFCode] = t.[OptionID]                      
WHERE DO.[mapJobsID] = @intJobsID                      
AND  t.[MinAge] <= dbo.CalcAge(DO.[EEBirthDate],@dteAnniversary)                      
AND  t.[MaxAge] >= dbo.CalcAge(DO.[EEBirthDate],@dteAnniversary)                      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update the DataOutPERAC06UnumESO table field EEVoluntaryLifeRequestedVolume', 1, -1, @@ERROR                      

/*************************************************************************                      
 Update EE Voluntary Life Amt to be underwritten                      
**************************************************************************/                      
UPDATE DO                      
SET  DO.[EEVoluntaryLifeAmttobeUnderwritten] = Cast(ISNULL(DO.[EEVoluntaryLifeRequestedVolume],0) as decimal(18,2)) - Cast(ISNULL(DO.[EEVoluntaryLifeCurrentVolume],0) as decimal(18,2))                      
FROM DataOutPERAC06UnumESO   DO                      
WHERE DO.[mapJobsID] = @intJobsID                      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Update Update EE Voluntary Life Amt to be underwritten', 1, -1, @@ERROR                      

/*************************************************************************                      
 Set any NULL EEVoluntaryLifeCurrentVolume to zero                      
**************************************************************************/                      
UPDATE DO                      
SET  DO.[EEVoluntaryLifeCurrentVolume] = ISNULL(DO.[EEVoluntaryLifeCurrentVolume],'0')                      
FROM DataOutPERAC06UnumESO   DO                      
WHERE DO.[mapJobsID] = @intJobsID                      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Set any NULL EEVoluntaryLifeCurrentVolume to zero', 1, -1, @@ERROR                      

/*************************************************************************                      
Error out terminated records                      
**************************************************************************/                      
UPDATE DO                      
SET  DO.[ErrorFlag]  = '1'                      
FROM DataOutPERAC06UnumESO DO                      
JOIN  PendingPersCoverage50  AS PPC                      
  ON  PPC.[mapJobsID]  =  DO.[mapJobsID]                      
  AND PPC.[PersonsID]  =  DO.[PersonsID]                      
JOIN  camProducts AS PROD                      
  ON  PROD.[EmployersID]  =  PPC.[EmployersID]                      
  AND PROD.[ProductsID]  = PPC.[ProductsID]                      
  AND PROD.[EmployerKey] = '14'                      
JOIN  camOptions AS OPT                      
  ON  OPT.[EmployersID]  =  PPC.[EmployersID]                      
  AND OPT.[ProductsID]  = PPC.[ProductsID]                      
  AND OPT.[OptionsID]  =  PPC.[OptionsID]                      
  AND OPT.[OptOutFlag] =  0                      
WHERE DO.[mapJobsID]    =  @intJobsID                      
AND  DO.[ErrorFlag] IS NULL                      
AND  ISNULL(PPC.[CoverageEndDate],'') != ''                      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Error out terminated records', 1, -1, @@ERROR                      



IF @@ERROR != 0                       
 BEGIN                      
  SET  @intError = 10                      
  GOTO  ERRORHANDLER                      
 END                      

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                      

/*************************************************************************                      
Update Action Code when EEVoluntaryLifeAmttobeUnderwritten increases                  
*************************************************************************/               
SET @varLogMsg = 'Update Action Code when EEVoluntaryLifeAmttobeUnderwritten increases'             

UPDATE DI            
SET ActionFlag = 'C'            
FROM DataOutPERAC06UnumESO DI            
INNER JOIN ArchiveDataOutPERAC06UnumESO ARC            
ON DI.PersonsID = ARC.PersonsID AND DI.mapJobsID = ARC.mapJobsID             
WHERE DI.ActionFlag IS NULL             
AND DI.EEVoluntaryLifeAmttobeUnderwritten > ARC.EEVoluntaryLifeAmttobeUnderwritten            
AND DI.mapJobsID = @intJobsID            

IF @@ERROR != 0                       
 BEGIN                      
  SET  @intError = 10                      
  GOTO  ERRORHANDLER                      
 END                      

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                  

/*************************************************************************                      
CONVERSION                      
*************************************************************************/                      
SET @varLogMsg = 'Conversions'                      

EXEC sp_Conversion_ForJobTables @intEmployersID,                       
        @intJobsID                      


IF @@ERROR != 0                       
 BEGIN                      
  SET  @intError = 10                      
  GOTO  ERRORHANDLER                      
 END                      

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                      


/*************************************************************************                      
BUSINESS RULE                      
*************************************************************************/                      
exec sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutPERAC06UnumESO', 'EEBirthDate', 101                      
exec sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutPERAC06UnumESO', 'EEHireDate', 101                      

exec sp_br_RoundToWholeNumber   @intEmployersID, @intJobsID, 'DataOutPERAC06UnumESO', 'EEVoluntaryLifeAmttobeUnderwritten'                      

SET @varLogMsg = 'Business Rules'                      

IF @@ERROR != 0          
 BEGIN                      
  SET  @intError = 10                      
  GOTO  ERRORHANDLER                      
 END                      

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg                      


/***********************************************************                      
UPDATE THE TERMINATION RECORDS                      
***********************************************************/                      
IF @intTrackChanges = 1                       
 BEGIN                      
  /*********************************************                      
    Flag the New Records with a N                      
  *********************************************/                      
  SET @varLogMsg = 'sp_Change_Mark_New_Records'                      

  EXEC sp_Change_Mark_New_Records  @intEmployersID,                       
           @intJobsID,                       
           @vcAdditionalClause = '',                      
           @intAddBackTerm  = 1,                      
           @intAddBackChange = 0                      

  IF @@ERROR != 0                       
 BEGIN                      
    SET @intError = 10                      
    GOTO ERRORHANDLER                      
   END                      

  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1                    


 -- /*********************************************                      
 --     Start of QC #192615          
 --     Error Out Changed Record due only to EEVoluntaryLifeAmttobeUnderwritten DECREASING per QC #192615       
 --     (exclude any changes to other fields we are tracking changes on, such as AdditionalInformation)          
 -- *********************************************/              
 -- SET @varLogMsg = 'Error Out Changed Record due only to EEVoluntaryLifeAmttobeUnderwritten DECREASING'           

 -- UPDATE DO          
 -- SET DO.[ErrorFlag] = '99'          
 -- FROM DataOutPERAC06UnumESO DO          
 --INNER JOIN ArchiveDataOutPERAC06UnumESO ADO          
 -- ON DO.[mapJobsID] = ADO.[mapJobsID]          
 -- AND DO.[PersonsID] = ADO.[PersonsID]          
 -- WHERE DO.[mapJobsID] = @intJobsID          
 -- AND CAST(DO.[EEVoluntaryLifeAmttobeUnderwritten] as decimal(18,2)) < CAST(ADO.[EEVoluntaryLifeAmttobeUnderwritten] as decimal(18,2)) --QC #192615    
 -- AND DO.[ActionFlag] = 'C'          
 -- AND DO.[AdditionalInformation] = ADO.[AdditionalInformation]          

 -- IF @@ERROR != 0                       
 --    BEGIN                      
 --     SET @intError = 11                    
 --     GOTO ERRORHANDLER                      
 --  END           

 -- EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1              

  --/*********************************************                              
  --    Error records If EEVoluntaryLifeCurrentVolume = EEVoluntaryLifeRequestedVolume per ISD Version 2014.02  
  --*********************************************/              
  --SET @varLogMsg = 'Error records If EEVoluntaryLifeCurrentVolume = EEVoluntaryLifeRequestedVolume' --QC #192615            

  --UPDATE DO          
  --SET DO.[ErrorFlag] = '91'          
  --FROM DataOutPERAC06UnumESO DO                 
  --WHERE DO.[mapJobsID] = @intJobsID          
  --AND CAST(DO.[EEVoluntaryLifeCurrentVolume] as decimal(18,2)) = CAST(DO.[EEVoluntaryLifeRequestedVolume] as decimal(18,2))    
  --AND DO.[ActionFlag] IN ('N','C')               

  --IF @@ERROR != 0                       
  --   BEGIN                      
  --    SET @intError = 11                    
  --    GOTO ERRORHANDLER                     
  -- END           

  --EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1    

  /*********************************************                      
      END QC #192615          
  *********************************************/             


  SET @varLogMsg = 'Track Changes Logic'                      

  IF @@ERROR != 0                       
  BEGIN                      
   SET  @intError = 10                      
   GOTO  ERRORHANDLER                      
  END                      

  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1               

 END                      


/*************************************************************************                      
 Date Formatting for Terms added back (if needed)                      
*************************************************************************/                      
--EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutActivisionC09ADPFSAED', 'DependentCareEligDate',    999,  0                      

/*                      
SET @varLogMsg = 'Term add-back Formatting'                      

IF @@ERROR != 0                       
 BEGIN                      
  SET  @intError = 10                      
  GOTO  ERRORHANDLER                      
 END                      

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Term add-back Formatting'                      
*/                      
/*************************************************************************                      
HEADER / TRAILER                      
*************************************************************************/                      



RETURN                      


ERRORHANDLER:                      
	--Get the SP Name
	Select @varSPName = OBJECT_NAME(@@PROCID)

	

 -- Store the Error Message in the var                      
 SELECT @varMessage =                       
  CASE @intError                      
   WHEN 10 THEN 'Error at ' + @varLogMsg                      
   ELSE 'General Error at #' + Cast(@intError as varchar)                      
  END                      

 --This will Raise the Error with the SP Name :: Error Message Set Above                      
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')                      

 /*************************************************************************                      
  Log Error and Conclude Job Logging to mapDataProcessorMonitor                      
 *************************************************************************/                      
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, 'Error', @varMessage, 0 ,0                      


 RAISERROR(@varMessage, 16, 1)                      

 RETURN 
 go
 dba.stagetodbo
 go
