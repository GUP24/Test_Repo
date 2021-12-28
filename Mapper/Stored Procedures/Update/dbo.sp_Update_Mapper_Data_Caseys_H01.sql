CREATE PROCEDURE stage.sp_Update_Mapper_Data_Caseys_H01  
        (  
        @intEmployersID  as int,   
        @intJobsID    as int  
        )  
  
AS  
  
  
/******************************************************************  
Purpose : This Proc will perform customized Demo load logic per the ISD  
  
Inputs  :   EmployersID  
   JobID  
    
Returns :   None  
  
Authors : Richard W Collins 07/07/2009 TD #3491 (BAEDI)   
  
History: Gopala    11/12/2009 TD #3667 (BAEDI)  
        Added logic to modify Hire date for new hires and rehires. Per campus logic described  
        below.  
          
   Gopala    02/23/2010 TD #3771 (BAEDI)  
        remove the logic added to file to calculate the hiredate to accommodate waiting periods.   
        This will be handled by a Campus Enhancement waiting to go into production now.  
          
   Anthony    03/01/2010 TD #3776 (BAEDI)  
        Salary 1,2,3 Logic for New Hires and Newly Eligble  
          
Notes:    
  
Sample:  
  
exec  sp_Update_Mapper_Data_Caseys_H01 133, 1317  
*******************************************************************/  
  
SET NOCOUNT ON  
  
DECLARE @intError    int  
DECLARE @varMessage    varchar(255)  
DECLARE @varSPName    varchar(50)  
DECLARE @intmapErrorCodesID  int  
DECLARE @cErrorTypeDflt   char(1)  
DECLARE @iInternalReviewDflt int  
DECLARE @iExternalReviewDflt int  
  
DECLARE @varStoredProc   varchar(200)  
DECLARE @varLogMsg    varchar(200)  
DECLARE @intLogLoadID   int  
  
/*  
 DECLARE @intEmployersID  int  
 DECLARE @intJobsID   int  
 SET @intEmployersID   = 133  
 SET @intJobsID     = 1317  
*/  
  
  
  
SET @varStoredProc = 'sp_Update_Mapper_Data_CVS_Caremark_H01'  
  
  
/*************************************************************************  
 Get current Load Log ID for this job  
*************************************************************************/  
EXEC sp_dp_GetCurrentLoadLogID @intJobsID, @intLogLoadID OUTPUT  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, 'Get Load Log ID', 1  
  
/*************************************************************************  
 Update Salary 2 and 3 with Salary 2 and 3 from Campus - Frozen Salaries
*************************************************************************/  
  
SET @varLogMsg = ' Update Salary 2 and 3 with Salary 2 and 3 from Campus - Frozen Salaries'  
  
UPDATE PSV  
SET  Salary2Value = PSVC.Salary2Value,  
	 Salary3Value = PSVC.Salary3Value   
FROM PersonsCampus PC  
   INNER JOIN Persons50 P  
    ON  PC.[PersonsID] =  P.[CampusPersonsID]  
   INNER JOIN PersonSalaryValue50 PSV  
    ON   P.[mapJobsID] = PSV.[mapJobsID]  
    AND  P.[PersonsID] = PSV.[PersonsID]  
   INNER JOIN PersonSalaryValueCampus PSVC
    ON   PSV.[CampusPersonsID] = PSVC.[PersonsID]  
WHERE PSV.[mapJobsID] = @intJobsID   
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
 
/*************************************************************************  
 Update Selary 2 and 3 with Salary 1 for New hires  
 TD# 3776 - TAB: new salary logic being added  
*************************************************************************/  
  
SET @varLogMsg = 'Update Salary 2 and 3 with Salary 1 for New hires'  
  
UPDATE PSV  
SET  Salary2Value = Salary1Value,  
  Salary3Value = Salary1Value -- Update Salary3Value :TAB  
FROM PersonSalaryValue50 PSV  
  INNER JOIN Persons50 P  
   ON   P.[mapJobsID] = PSV.[mapJobsID]  
   AND  P.[PersonsID] = PSV.[PersonsID]  
   AND  P.[CampusPersonsID] IS NULL  
WHERE PSV.[mapJobsID] = @intJobsID  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
  
/*************************************************************************  
 Update Selary 2 and 3 with Salary 1 for ReHires  
 TD# 3776 - TAB: new salary logic being added  
*************************************************************************/  
  
SET @varLogMsg = 'Update Salary 2 and 3 with Salary 1 for ReHires'  
  
UPDATE PSV  
SET  Salary2Value = Salary1Value,  
  Salary3Value = Salary1Value   
FROM PersonsCampus PC  
   INNER JOIN Persons50 P  
    ON  PC.[PersonsID]   =  P.[CampusPersonsID]  
    AND  PC.[eePersonStatusID] = 1     
   INNER JOIN PersonSalaryValue50 PSV  
    ON   P.[mapJobsID] = PSV.[mapJobsID]  
    AND  P.[PersonsID] = PSV.[PersonsID]  
    AND  P.[eePersonStatusID] = 14       
WHERE PSV.[mapJobsID] = @intJobsID   
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR   
/*************************************************************************  
 Update Selary 2 and 3 with Salary 1 for newly eligible  
 TD# 3776 - TAB: new salary logic being added  
*************************************************************************/  
  
SET @varLogMsg = 'Update Salary 2 and 3 with Salary 1 for newly eligible'  
  
UPDATE PSV  
SET  Salary2Value = Salary1Value,  
  Salary3Value = Salary1Value   
FROM PersonsCampus PC  
   INNER JOIN Persons50 P  
    ON  PC.[PersonsID] =  P.[CampusPersonsID]  
    AND  PC.[eeClassID] = 29     
   INNER JOIN PersonSalaryValue50 PSV  
    ON   P.[mapJobsID] = PSV.[mapJobsID]  
    AND  P.[PersonsID] = PSV.[PersonsID]  
    AND  P.[eeClassID] != 29       
WHERE PSV.[mapJobsID] = @intJobsID   
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    


  
/*************************************************************************  
 Update Hire date with calculated hire date per logic below  
 TD #3667  
   
 Set @CalculatedDate = dateadd(day,89,@HireDate)    
   
 if @timingsid  =  2     
    begin    
      select @vMonth = datepart(mm, @CalculatedDate)    
   -- Increase the year by one when @vmonth is 12    
      if @vmonth = 12    
    Begin    
         select @vmonth = 1    
     select @EffDate = dateadd(yy,1,convert(smalldatetime, str(@vmonth)     
     + '/1/' + str(datepart(yyyy, @CalculatedDate)),101))       
    End    
   else    
        Begin     
     select @vmonth = @vmonth + 1    
        select @EffDate = convert(smalldatetime, str(@vmonth) + '/1/' +     
     str(datepart(yyyy, @CalculatedDate)),101)    
      End    
  end    
  
*************************************************************************/  
/* #3771  
SET @varLogMsg = 'Update Hire Date for New hires'  
  
DECLARE @intTotalRecords int    
DECLARE @intRecordCount   int    
DECLARE @CalculatedDate     smalldatetime   
DECLARE @EffDate       smalldatetime   
DECLARE @vMonth    int    
  
CREATE TABLE #tbl    
 (    
  RecordID  int    Identity(1, 1) NOT NULL,    
  PersonsID  int,  
  HireDate  smalldatetime  
 )    
  
-- New Hires  
INSERT INTO #tbl (PersonsID, HireDate)    
SELECT  P.PersonsID, cast(P.HireDate as smalldatetime)  
FROM Persons50 P  
  LEFT JOIN PersonsCampus PC  
   ON   P.[mapJobsID] = PC.[mapJobsID]  
   AND  P.[SSN]   = PC.[SSN]  
WHERE P.[mapJobsID] = @intJobsID  
AND  PC.PersonsID IS NULL  
  
-- Rehires  
INSERT INTO #tbl (PersonsID, HireDate)    
SELECT  P.PersonsID, cast(P.HireDate as smalldatetime)  
FROM Persons50 P  
  INNER JOIN PersonsCampus PC  
   ON   P.[mapJobsID] = PC.[mapJobsID]  
   AND  P.[SSN]   = PC.[SSN]  
   AND  PC.[eePersonStatusID] <> 14 -- not active in campus  
WHERE P.[mapJobsID] = @intJobsID  
  
-- Get record count  
SELECT  @intTotalRecords = COUNT(*)     
FROM  #tbl  
     
SET @intRecordCount = 0    
-- Loop Through all record  
WHILE (@intRecordCount < @intTotalRecords)    
   BEGIN    
     SET @intRecordCount = @intRecordCount + 1    
  
  Select @CalculatedDate = dateadd(day,89,HireDate)    
    FROM #tbl t  
    WHERE t.RecordID = @intRecordCount  
   
  select @vMonth = datepart(mm, @CalculatedDate)    
    -- Increase the year by one when @vmonth is 12    
  if @vmonth = 12    
   Begin    
    select @vmonth = 1    
    select @EffDate = dateadd(yy,1,convert(smalldatetime, str(@vmonth)     
    + '/1/' + str(datepart(yyyy, @CalculatedDate)),101))       
   End    
  else    
   Begin     
    select @vmonth = @vmonth + 1    
       select @EffDate = convert(smalldatetime, str(@vmonth) + '/1/' +     
    str(datepart(yyyy, @CalculatedDate)),101)    
   End    
     
 UPDATE t  
 SET HireDate = dateadd(dd,-90,@EffDate)   
 FROM #tbl t  
 WHERE t.RecordID = @intRecordCount  
  
END  
     
UPDATE P  
SET  HireDate = t.HireDate  
FROM Persons50 P  
  INNER JOIN #tbl t  
   ON P.[PersonsID] = t.PersonsID  
WHERE P.[mapJobsID] = @intJobsID  
  
DROP TABLE #tbl  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
*/  
/*************************************************************************  
 Do not load update Hire Date for existing EEs if the HireDate on the  
 file is same as the Adjusted Hire Date in Campus. This is due to the  
 fact the Hire Date is a computed value in Campus and not the Hire Date  
 sent on the file (which is in fact stored in the Adj Hire Date).  
 TD #3667  
*************************************************************************/  
/* #3771  
SET @varLogMsg = 'Do not update Hire date for existing EEs if no date change'  
  
UPDATE P  
SET  HireDate = PC.[HireDate]  
FROM Persons50 P  
  INNER JOIN PersonsCampus PC  
   ON PC.SSN = P.SSN  
   AND PC.[AdjustedHireDate] = P.[HireDate]  
   AND PC.[eePersonStatusID] = 14  
WHERE P.mapJobsID = @intJobsID   
  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
*/  
/*************************************************************************  
 Do not load New Hires in Class 29 (BAFFClassID = 10)  
*************************************************************************/  
  
SET @varLogMsg = 'Do not New Hires in Class 29 (BAFFClassID = 10)'  
  
UPDATE P  
SET  ChangeFlag = 'P'  
FROM Persons50 P  
  LEFT JOIN PersonsCampus PC  
   ON PC.SSN = P.SSN  
WHERE P.mapJobsID = @intJobsID   
AND  PC.PersonsID IS NULL  
AND  P.eeClassID = 29  
AND  ISNULL(P.ChangeFlag,'') != 'P'  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
SET @varLogMsg = 'Do not New Hires in Class 29 - PersonSalaryValue50'  
  
UPDATE PSV  
SET  ChangeFlag = 'P'  
FROM Persons50 P  
  INNER JOIN PersonSalaryValue50 PSV  
   ON PSV.PersonsID = P.PersonsID  
  LEFT JOIN PersonsCampus PC  
   ON PC.SSN = P.SSN  
WHERE P.mapJobsID = @intJobsID   
AND  PC.PersonsID IS NULL  
AND  P.eeClassID = 29  
AND  ISNULL(PSV.ChangeFlag,'') != 'P'  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
   
SET @varLogMsg = 'Do not New Hires in Class 29 - PersonInfoValue50'  
  
UPDATE PIV  
SET  ChangeFlag = 'P'  
FROM Persons50 P  
  INNER JOIN PersonInfoValue50 PIV  
   ON PIV.PersonsID = P.PersonsID  
  LEFT JOIN PersonsCampus PC  
   ON PC.SSN = P.SSN  
WHERE P.mapJobsID = @intJobsID   
AND  PC.PersonsID IS NULL  
AND  P.eeClassID = 29  
AND  ISNULL(PIV.ChangeFlag,'') != 'P'  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
  
SET @varLogMsg = 'Do not New Hires in Class 29 - PersonOrgDateValue50'  
  
UPDATE POD  
SET  ChangeFlag = 'P'  
FROM Persons50 P  
  INNER JOIN PersonOrgDateValue50 POD  
   ON POD.PersonsID = P.PersonsID  
  LEFT JOIN PersonsCampus PC  
   ON PC.SSN = P.SSN  
WHERE P.mapJobsID = @intJobsID   
AND  PC.PersonsID IS NULL  
AND  P.eeClassID = 29  
AND  ISNULL(POD.ChangeFlag,'') != 'P'  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
   
SET @varLogMsg = 'Do not New Hires in Class 29 - PersonOrgValue50'  
  
UPDATE POV  
SET  ChangeFlag = 'P'  
FROM Persons50 P  
  INNER JOIN PersonOrgValue50 POV  
   ON POV.PersonsID = P.PersonsID  
  LEFT JOIN PersonsCampus PC  
   ON PC.SSN = P.SSN  
WHERE P.mapJobsID = @intJobsID   
AND  PC.PersonsID IS NULL  
AND  P.eeClassID = 29  
AND  ISNULL(POV.ChangeFlag,'') != 'P'  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
   
SET @varLogMsg = 'Do not New Hires in Class 29 - PersonAdditionalInfo50'  
  
UPDATE PAI  
SET  ChangeFlag = 'P'  
FROM Persons50 P  
  INNER JOIN PersonAdditionalInfo50 PAI  
   ON PAI.PersonsID = P.PersonsID  
  LEFT JOIN PersonsCampus PC  
   ON PC.SSN = P.SSN  
WHERE P.mapJobsID = @intJobsID   
AND  PC.PersonsID IS NULL  
AND  P.eeClassID = 29  
AND  ISNULL(PAI.ChangeFlag,'') != 'P'  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
   
SET @varLogMsg = 'Do not New Hires in Class 29 - PersonSalaryIllustration50'  
  
UPDATE PSI  
SET  ChangeFlag = 'P'  
FROM Persons50 P  
  INNER JOIN PersonSalaryIllustration50 PSI  
   ON PSI.PersonsID = P.PersonsID  
  LEFT JOIN PersonsCampus PC  
   ON PC.SSN = P.SSN  
WHERE P.mapJobsID = @intJobsID   
AND  PC.PersonsID IS NULL  
AND  P.eeClassID = 29  
AND  ISNULL(PSI.ChangeFlag,'') != 'P'  
 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR    
  
  
  
  
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 6  
  
  GOTO ERRORHANDLER  
 END  
   
RETURN  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error There was a Problem Updating AddressChangeDate with Campus AddressChangeDate'  
   WHEN 2 THEN 'Error There was a Problem Updating AddressChangeDate with FileLoadDate'  
   WHEN 3 THEN 'Error There was a Problem Updating LocationChangeDate with Campus LocationChangeDate'  
   WHEN 4 THEN 'Error There was a Problem Updating LocationChangeDate with FileLoadDate'  
   WHEN 5 THEN 'Error There was a Problem Updating LocationChangeDate And AddressChangeDate with HireDate'  
     
     
  END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  

go
dba.stagetodbo
go
