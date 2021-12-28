CREATE PROCEDURE stage.sp_TrackChanges_834_DataIO_RemoveBlankSegments  
        (  
        @intJobID as int  
        )  
  
  
AS  
  
  
/******************************************************************  
Purpose : This procedure will exclude any segments that are "blank" in that they do not contain any data other than qualifiers, etc.  
   This code will check for NULLs and blanks.  
  
Inputs  :   JobID  
    
Returns :   None  
  
Authors : Bobby Viall   10/13/2010  
  
History : Bobby Viall   10/12/2011  
     Changed IncludeInFile criteria from '= 1' to 'IN (0,1)' to ensure ALL blank records are excluded  
  
Notes :  
  
*******************************************************************/  
  
SET NOCOUNT ON  
  
DECLARE @intError  int  
DECLARE @varMessage  varchar(255)  
DECLARE @varSPName  varchar(50)  
  
DECLARE @varStoredProc varchar(200)  
DECLARE @varLogMsg  varchar(500)  
  
  
SET @varLogMsg = 'Exclude blank N3 records'  
  
UPDATE  DO   
SET  IncludeInFile  = 77   
FROM  DataIO834N3 DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.N301_Address_Information, ''))) = ''   
 AND LTRIM(RTRIM(ISNULL(DO.N302_Address_Information, ''))) = ''   
 AND DO.IncludeInFile IN (0,1)  
 AND DO.mapSegmentID  IN (217, 227, 231, 235, 239, 243)  
 AND DO.mapJobID   = @intJobID  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
   
SET @varLogMsg = 'Exclude blank N4 records'  
  
UPDATE  DO   
SET  IncludeInFile  = 77   
FROM  DataIO834N4 DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.N401_City_Name, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.N402_State_Or_Prov_Code, ''))) = ''   
 AND LTRIM(RTRIM(ISNULL(DO.N403_Postal_Code, '')))   = ''   
 AND LTRIM(RTRIM(ISNULL(DO.N404_Country_Code, '')))   = ''   
 AND LTRIM(RTRIM(ISNULL(DO.N406_Location_Identifier, ''))) = ''   
 AND DO.IncludeInFile IN (0,1)  
 AND DO.mapSegmentID  IN (218, 228, 232, 236, 240, 244, 254)  
 AND DO.mapJobID   = @intJobID  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
   
SET @varLogMsg = 'Exclude blank PER records'  
  
UPDATE  DO   
SET  IncludeInFile  = 77   
FROM  DataIO834PER DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.PER02_Name, '')))      = ''   
 AND LTRIM(RTRIM(ISNULL(DO.PER04_Comm_Number, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.PER06_Comm_Number, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.PER08_Comm_Number, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.PER09_Contact_Inq_Reference, ''))) = ''   
 AND DO.IncludeInFile IN (0,1)  
 AND DO.mapSegmentID  IN (216, 230, 234, 238, 242, 255)  
 AND DO.mapJobID   = @intJobID  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
   
SET @varLogMsg = 'Exclude blank DTP records'  
  
UPDATE  DO   
SET  IncludeInFile  = 77   
FROM  DataIO834DTP DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.DTP03_Date_Time_Period, ''))) = ''   
 AND DO.IncludeInFile IN (0,1)  
 AND DO.mapSegmentID  IN (214, 246, 248, 260)  
 AND DO.mapJobID   = @intJobID  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
   
  
SET @varLogMsg = 'Exclude blank REF records'  
  
UPDATE  DO   
SET  IncludeInFile  = 77   
FROM  DataIO834REF DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.REF02_Reference_Ident, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.REF03_Description, '')))   = ''   
 AND LTRIM(RTRIM(ISNULL(DO.REF04_Reference_Identifier, ''))) = ''   
 AND DO.IncludeInFile IN (0,1)  
 AND DO.mapSegmentID  IN (211, 212, 213, 250)  -- Didn't include mapSegmentID = 203 because it is REQUIRED.  
 AND DO.mapJobID   = @intJobID  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
  
-- Remove any segments that may have been added back from the Archives that  
-- are no longer being sent (change to job configuration in Mapper)  
SET @varLogMsg = 'Cursor: Tables names LIKE DataIO834%'  
  
DECLARE @sql varchar(4000),  
  @table varchar(255)  
    
DECLARE csr CURSOR fast_forward FOR  
 SELECT name  
 FROM sys.objects  
 WHERE type = 'u'  
  AND name LIKE 'DataIO834%'  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
    
  
OPEN csr  
FETCH NEXT FROM csr INTO @table  
WHILE @@fetch_status = 0  
 BEGIN  
  SET @varLogMsg = 'Exclude records from tables that are not included in mapJobsDMTable'  
    
  SET @sql = ' UPDATE DO  
      SET  IncludeInFile  = 87   
      FROM ' + @table + ' DO  
      WHERE DO.mapJobID   = ' + cast(@intJobID as varchar) + '  
       AND DO.IncludeInFile IN (0,1)   
       AND DO.mapDMTableID  NOT IN ( SELECT mapDMTableID  
                FROM mapJobsDMTable  
                WHERE mapJobsID = ' + cast(@intJobID as varchar) + ') '  
  EXEC (@sql)  
    
  IF @@ERROR != 0   
   BEGIN  
    SET @intError = 1  
    GOTO ERRORHANDLER  
   END  
   
  FETCH NEXT FROM csr INTO @table  
 END  
   
CLOSE csr  
DEALLOCATE csr  
               
IF @@ERROR != 0   
 BEGIN  
  SET @intError = 1  
  GOTO ERRORHANDLER  
 END  
  
  
  
/*********************************************************************  
 These shouldn't be needed but have been scripted just in case  
 HD, DMG, HLH, ICM, LUI, LX  
*********************************************************************/  
/*  
UPDATE  DO   
SET  IncludeInFile = 77   
FROM  DataIO834HD DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.HD01_Maintenance_Type_Code, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HD02_Maintain_Reason_Code, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HD03_Insurance_Line_Code, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HD04_Plan_Cvrg_Description, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HD05_Coverage_Level_Code, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HD06_Count, '')))      = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HD07_Count, '')))      = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HD08_Underwrite_Decide_Code, ''))) = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HD09_Yes_No_Cond_Resp_Code, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HD10_Drug_House_Code, '')))   = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HD11_Yes_No_Cond_Resp_Code, '')))  = ''   
 AND DO.IncludeInFile           = 1  
 AND DO.mapSegmentID            = 247  
 AND DO.mapJobID             = @intJobID  
  
  
UPDATE  DO   
SET  IncludeInFile = 77   
FROM  DataIO834DMG DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.DMG02_Date_Time_Period, '')))   = ''   
 AND LTRIM(RTRIM(ISNULL(DO.DMG03_Gender_Code, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.DMG04_Marital_Status_Code, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.DMG05_Race_Or_Ethnic_Code, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.DMG06_Citizenship_Status_Code, ''))) = ''   
 AND LTRIM(RTRIM(ISNULL(DO.DMG07_Country_Code, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.DMG08_Basis_Of_Verif_Code, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.DMG09_Quantity, '')))     = ''   
 AND DO.IncludeInFile           = 1  
 AND DO.mapSegmentID            IN (219, 225)  
 AND DO.mapJobID             = @intJobID  
  
   
UPDATE  DO   
SET  IncludeInFile = 77   
FROM  DataIO834HLH DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.HLH01_Health_Relate_Code, ''))) = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HLH02_Height, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HLH03_Weight, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HLH04_Weight, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HLH05_Description, '')))   = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HLH06_Current_Health_Code, ''))) = ''   
 AND LTRIM(RTRIM(ISNULL(DO.HLH07_Description, '')))   = ''   
 AND DO.IncludeInFile          = 1  
 AND DO.mapSegmentID           = 222  
 AND DO.mapJobID            = @intJobID  
  
  
UPDATE  DO   
SET  IncludeInFile = 77   
FROM  DataIO834ICM DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.ICM01_Frequency_Code, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.ICM02_Monetary_Amount, '')))  = ''   
 AND LTRIM(RTRIM(ISNULL(DO.ICM03_Quantity, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.ICM04_Location_Identifier, ''))) = ''   
 AND LTRIM(RTRIM(ISNULL(DO.ICM05_Salary_Grade, '')))   = ''   
 AND LTRIM(RTRIM(ISNULL(DO.ICM06_Currency_Code, '')))  = ''   
 AND DO.IncludeInFile          = 1  
 AND DO.mapSegmentID           = 220  
 AND DO.mapJobID            = @intJobID  
  
  
UPDATE  DO   
SET  IncludeInFile = 77   
FROM  DataIO834LUI DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.LUI02_ID_Code, '')))    = ''   
 AND LTRIM(RTRIM(ISNULL(DO.LUI03_Description, '')))   = ''   
 AND LTRIM(RTRIM(ISNULL(DO.LUI04_Use_Of_Lang_Indica, ''))) = ''   
 AND LTRIM(RTRIM(ISNULL(DO.LUI05_Language_Prof_Indica, ''))) = ''   
 AND DO.IncludeInFile          = 1  
 AND DO.mapSegmentID           = 223  
 AND DO.mapJobID            = @intJobID  
  
  
UPDATE  DO   
SET  IncludeInFile = 77   
FROM  DataIO834LX DO  
WHERE  LTRIM(RTRIM(ISNULL(DO.LX01_Assigned_Number, ''))) = ''   
 AND DO.IncludeInFile         = 1  
 AND DO.mapSegmentID          = 252  
 AND DO.mapJobID           = @intJobID  
*/  
   
  
RETURN  
  
  
  
ERRORHANDLER:  
 --Get the SP Name  
SELECT @varSPName = OBJECT_NAME(@@PROCID)


  
 -- Store the Error Message in the var  
 SELECT @varMessage =   
  CASE @intError  
   WHEN 1 THEN 'Error: There was a problem with ' + @varLogMsg + '.'  
   END  
  
 --This will Raise the Error with the SP Name :: Error Message Set Above  
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')  
 RAISERROR(@varMessage, 16, 1)  
  
 RETURN  


go
dba.stagetodbo
go
