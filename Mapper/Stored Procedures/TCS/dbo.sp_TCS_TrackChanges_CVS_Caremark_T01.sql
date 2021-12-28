CREATE PROCEDURE stage.sp_TCS_TrackChanges_CVS_Caremark_T01  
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
Purpose : This Proc will run TCS track change logic for the   
   CVS/Caremark T01 file  
  
Inputs  :   EmployersID  
   JobID  
   LoadLogID  
   TestMode  
   AuditMode  
   TrackChanges  
    
Returns :   None  
  
Authors : Richard W Collins  TD #xxxx 4/6/2009  
  
   Gopala     TD #3443 6/16/2009 Modified  
         Added logic to error out all records from the following tables:  
         DataOutTCSDeduction  
         DataOutTCSFMLA1  
         DataOutTCSFMLA2  
           
   Anthony Bowman   TD #3600 10/12/2009  
         Update Termination Date data and Employment Status  
         
   Gopala			TD #3600 10/23/2009
   		 Update Termination Date data and Employment Status
   		 
   Gopala			TD #3600 10/27/2009
   		 Error out data in all tables if the person in the main table is in error.
   		 
   Gopala			TD #3743 01/28/2010
   		 Update Country = PR if State = PR
  
History:   
  
Notes:    
  
Sample:  
  
DECLARE @intEmployersID  int  
DECLARE @intJobsID   int  
DECLARE @intLogLoadID  int  
DECLARE @intTestMode  int  
DECLARE @intAuditMode  int  
DECLARE @intTrackChanges int  
  
SET  @intEmployersID  = 131  
SET  @intJobsID    = 1303  
SET  @intLogLoadID   = -1  
SET  @intTestMode   = 1  
SET  @intAuditMode  = 0  
SET  @intTrackChanges = 0  
  
  
EXEC  [dbo].[sp_TCS_TrackChanges_CVS_Caremark_T01] @intEmployersID,   
              @intJobsID,  
              @intLogLoadID,  
              @intTestMode,  
              @intAuditMode,  
              @intTrackChanges  
*******************************************************************/  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
DECLARE @varSPName    varchar(50)  
DECLARE @varStoredProc   varchar(200)  
DECLARE @varLogMsg    varchar(200)  
  
DECLARE @varParamList   varchar (200)  
DECLARE @varLog     varchar(255)  
DECLARE @varInterfaceSPName  varchar(50)  
DECLARE @varLogComment   varchar(255)  
  
  
  
/*  
 DECLARE @intEmployersID  int  
 DECLARE @intJobsID   int  
 DECLARE @intLogLoadID  int  
 DECLARE @intTestMode  int  
 DECLARE @intAuditMode  int  
 DECLARE @intTrackChanges int  
  
 SET  @intEmployersID  = 131  
 SET  @intJobsID    = 1303  
 SET  @intLogLoadID   = -1  
 SET  @intTestMode   = 1  
 SET  @intAuditMode  = 0  
 SET  @intTrackChanges = 0  
*/  
  
  
SET NOCOUNT ON  
  
SET @varStoredProc = 'sp_TCS_TrackChanges_CVS_Caremark_T01'  
  
 
/********************************************************************************************  
     TD #3743 - Update Country = PR if State = PR
********************************************************************************************/  
SET @varLogMsg = 'Update Country = PR if State = PR'

UPDATE DO  
SET  [CountryCode]   =  'PR' 
FROM DataOutTCSDemo AS DO  
WHERE DO.[mapJobsID]    = @intJobsID  
AND  DO.[ResidenceStateProvince]   = 'PR'  
 
 	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/********************************************************************************************  
  
   TD #3600 - Update Termination Date Logic
     
********************************************************************************************/   
SET @varLogMsg = 'TCS Update Termination Date Logic'

/********************************************************************************************  
    Send TerminationDate  
********************************************************************************************/  
UPDATE DO  
SET  [EmploymentTerminationDate]   =  P.[TerminationDate]  
FROM DataOutTCSDemo AS DO  
  INNER JOIN Persons66 P  
   ON DO.[mapJobsID]    = P.[mapJobsID]  
   AND DO.[PersonsID]    = P.[PersonsID]  
   AND P.[eePersonStatusID]  = 1  
WHERE DO.[mapJobsID]    = @intJobsID  
AND  DO.[ActionFlag]   = 'T'  
  
  
/********************************************************************************************  
    Send DeathDate  
********************************************************************************************/  
  
UPDATE DO  
SET  [EmploymentTerminationDate]   =  P.[DeathDate]  
FROM DataOutTCSDemo AS DO  
  INNER JOIN Persons66 P  
   ON DO.[mapJobsID]    = P.[mapJobsID]  
   AND DO.[PersonsID]    = P.[PersonsID]  
   AND P.[eePersonStatusID]  = 2  
WHERE DO.[mapJobsID]    = @intJobsID  
AND  DO.[ActionFlag]   = 'T'  
  
/********************************************************************************************  
    Send RetirementDate  
********************************************************************************************/  
  
UPDATE DO  
SET  [EmploymentTerminationDate]   =  P.[RetirementDate]  
FROM DataOutTCSDemo AS DO  
  INNER JOIN Persons66 P  
   ON DO.[mapJobsID]    = P.[mapJobsID]  
   AND DO.[PersonsID]    = P.[PersonsID]  
   AND P.[eePersonStatusID]  = 3  
WHERE DO.[mapJobsID]    = @intJobsID  
AND  DO.[ActionFlag]   = 'T'  
  
	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR
/********************************************************************************************  
  
   END Termination Date Logic  
     
********************************************************************************************/   

/********************************************************************************************  
  
   Employment Status Logic  --TD #3600
     
********************************************************************************************/   
SET @varLogMsg = 'TCS Update Employment Status Logic'

UPDATE DO  
SET  [EmploymentStatus]   =  'ACT'  
FROM DataOutTCSDemo AS DO  
  INNER JOIN ArchiveDataOutTCSDemo ADO  
   ON DO.[mapJobsID]    = ADO.[mapJobsID]  
   AND DO.[PersonsID]    = ADO.[PersonsID]  
  INNER JOIN Persons66 P  
   ON DO.[mapJobsID]    = P.[mapJobsID]  
   AND DO.[PersonsID]    = P.[PersonsID]  
   AND P.[eePersonStatusID]  IN (1,2,3)  
WHERE DO.[mapJobsID]       = @intJobsID  
AND  DO.[ActionFlag]      = 'T'  
    
UPDATE DO  
SET  [EmploymentStatus]   =  'LOA'  
FROM DataOutTCSDemo AS DO  
  INNER JOIN Persons66 P  
   ON DO.[mapJobsID]    = P.[mapJobsID]  
   AND DO.[PersonsID]    = P.[PersonsID]  
   AND P.[eePersonStatusID]  IN (4)  
WHERE DO.[mapJobsID]       = @intJobsID  
AND  DO.[ActionFlag]      = 'T'  
    
UPDATE DO  
SET  [EmploymentStatus]   =  'DIS'  
FROM DataOutTCSDemo AS DO  
  INNER JOIN Persons66 P  
   ON DO.[mapJobsID]    = P.[mapJobsID]  
   AND DO.[PersonsID]    = P.[PersonsID]  
   AND P.[eePersonStatusID]  IN (17)  
WHERE DO.[mapJobsID]       = @intJobsID  
AND  DO.[ActionFlag]      = 'T'  

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR


/********************************************************************************************  
  
   TD #3600 - Update Coverage Termination Date Logic
     
********************************************************************************************/   
SET @varLogMsg = 'TCS Update Coverage Termination Date Logic'

UPDATE DO  
SET  [CoverageTerminationDate]   =  ISNULL(PC.[CoverageEndDate], DATEADD(day, -1, PC.[CoverageBeginDate]))  
FROM DataOutTCSCoverage AS DO  
	  	INNER JOIN Persons66 P  
	   		ON DO.[mapJobsID]    = P.[mapJobsID]  
	   		AND DO.[PersonsID]    = P.[PersonsID]  
	   		AND P.[eePersonStatusID]  NOT IN (4,17)  
		INNER JOIN PersonCoverageCampus AS PC
			ON  PC.[PersonsID]			=	DO.[PersonsID]
		INNER JOIN camProducts 	AS PROD
			ON 	PROD.[ProductsID] 		= 	PC.[ProductsID]
			AND PROD.[EmployerKey]		= 	DO.[ProductBAFFCode]
--		INNER JOIN camOptions OPT
--			ON	OPT.[ProductsID]		=	PC.[ProductsID]
--			AND	OPT.[OptionsID]			=	PC.[OptionsID]
--			AND	OPT.[OptOutFlag]		=	1
WHERE DO.[mapJobsID]    = @intJobsID  
AND  DO.[ActionFlag]   = 'T'  

	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/********************************************************************************************  
  
   END Coverage Termination Date Logic  
     
********************************************************************************************/   
 
/********************************************************************************************  
  
   Elimination Logic  
     
********************************************************************************************/   
SET @varLogMsg = 'TCS Elimination Logic '
  
/**********************************************************************************************   
  Err the records that have CoverageEndDate date older than 60 days  
    
**********************************************************************************************/  
UPDATE DO  
SET  [ErrorFlag] = 5  
FROM DataOutTCSDemo DO  
WHERE DO.[mapJobsID] = @intJobsID  
AND  DO.[ErrorFlag] IS NULL  
AND  DATEDIFF(   
     d,   
     CAST(DO.[EmploymentTerminationDate] AS datetime),   
     GetDate()  
    ) >= 70  
  
  
exec sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutTCSDemo', 'EmploymentTerminationDate',   101  
  
 /*************************************************************************  
   Do not sent records with Division = 9999  
 *************************************************************************/    
/*  
 SET @varLogMsg = 'Error #1 - Do not sent records with Division  = 9999'  
  
 UPDATE DO  
 SET  [ErrorFlag]  =  '1'  
 FROM DataOutTCSCoverage AS DO  
 WHERE DO.[mapJobsID] = @intJobsID  
 AND  DO.Division = '9999'  
  
 UPDATE DOD  
 SET  [ErrorFlag]  =  '1'  
 FROM DataOutTCSDemo AS DOD  
   INNER JOIN DataOutTCSCoverage AS DOC  
   ON DOD.[mapJobsID]    = DOC.[mapJobsID]  
   AND DOD.[PersonsID]    = DOC.[PersonsID]  
   AND DOC.[ErrorFlag]    = '1'  
 WHERE DOD.[mapJobsID] = @intJobsID  
  EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
*/  
  
 SET @varLogMsg = 'Error #1 - Do not sent the tables DataOutTCSDeduction, DataOutTCSFMLA1, DataOutTCSFMLA2'  
  
 UPDATE DO  
 SET  [ErrorFlag]  =  '99'  
 FROM DataOutTCSDeduction AS DO  
 WHERE DO.[mapJobsID] = @intJobsID  
  
 UPDATE DO  
 SET  [ErrorFlag]  =  '99'  
 FROM DataOutTCSFMLA1 AS DO  
 WHERE DO.[mapJobsID] = @intJobsID  
  
 UPDATE DO  
 SET  [ErrorFlag]  =  '99'  
 FROM DataOutTCSFMLA2 AS DO  
 WHERE DO.[mapJobsID] = @intJobsID  
 
/********************************************************************************************  
   Error out Records in all tables if the person is in error in DataOutTCSDemo table
********************************************************************************************/   

 UPDATE DOD
 SET  [ErrorFlag]  =  '97'  
 FROM DataOutTCSCoverage AS DOD 
 		LEFT JOIN DataOutTCSDemo DO 
 			ON 	DO.PersonsID = DOD.PersonsID
 			AND DO.[ErrorFlag] IS NULL
 WHERE 	DOD.[mapJobsID] = @intJobsID  
 AND   	DO.[PersonsID] IS NULL
 AND	DOD.[ErrorFlag] IS NULL

 UPDATE DOD
 SET  [ErrorFlag]  =  '97'  
 FROM DataOutTCSDeduction AS DOD 
 		LEFT JOIN DataOutTCSDemo DO 
 			ON 	DO.PersonsID = DOD.PersonsID
 			AND DO.[ErrorFlag] IS NULL
 WHERE 	DOD.[mapJobsID] = @intJobsID  
 AND   	DO.[PersonsID] IS NULL
 AND	DOD.[ErrorFlag] IS NULL

 UPDATE DOD
 SET  [ErrorFlag]  =  '97'  
 FROM DataOutTCSFMLA1 AS DOD 
 		LEFT JOIN DataOutTCSDemo DO 
 			ON 	DO.PersonsID = DOD.PersonsID
 			AND DO.[ErrorFlag] IS NULL
 WHERE 	DOD.[mapJobsID] = @intJobsID  
 AND   	DO.[PersonsID] IS NULL
 AND	DOD.[ErrorFlag] IS NULL

 UPDATE DOD
 SET  [ErrorFlag]  =  '97'  
 FROM DataOutTCSFMLA2 AS DOD 
 		LEFT JOIN DataOutTCSDemo DO 
 			ON 	DO.PersonsID = DOD.PersonsID
 			AND DO.[ErrorFlag] IS NULL
 WHERE 	DOD.[mapJobsID] = @intJobsID  
 AND   	DO.[PersonsID] IS NULL
 AND	DOD.[ErrorFlag] IS NULL

 	EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
 
/********************************************************************************************  
  
   END Elimination Date Logic  
     
********************************************************************************************/   
  
  
/********************************************************************************************  
 Change Date Format   
********************************************************************************************/  
  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutTCSDemo', 'EmploymentTerminationDate', 101,  0  
EXEC sp_br_ChangeDateFormat  @intEmployersID, @intJobsID, 'DataOutTCSCoverage', 'CoverageTerminationDate', 101,  0  
  
      
  
   
SET NOCOUNT OFF  
  
RETURN  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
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
