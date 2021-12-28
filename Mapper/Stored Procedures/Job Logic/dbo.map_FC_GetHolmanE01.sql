--EXEC DBA.STAGETODBO              
              
   CREATE PROCEDURE stage.map_FC_GetHolmanE01              
        (              
        @intEmployersID  as int,               
        @varLocationCode as varchar(10) = NULL,              
        @intJobID as int            
        )              
              
              
AS              
              
              
/******************************************************************              
Purpose : This Proc will take data from the DataIOGeneric table to be used in output files               
              
Inputs  : EmployersID, JobID, LocationCode                
                
Returns : None              
              
Authors : Patrick Killalea 09/May/2011            
              
History:               
              
Notes:                
              
Sample: exec map_FC_GetHolmanE01 @intEmployersID, @varLocationCode, @intJobID             
              
DECLARE @varValue varchar(255)              
              
exec  sp_$SPName 'BenefitAmericaTaxID', @varValue OUTPUT              
              
SELECT @varValue              
              
*******************************************************************/              
              
DECLARE @intError  int              
DECLARE @varMessage  varchar(255)              
DECLARE @varSPName  varchar(50)              
DECLARE @dteFirstDate smalldatetime              
DECLARE @dte15thDate smalldatetime              
DECLARE @dteLastDate smalldatetime              
            
DECLARE @varEmployersID varchar(30)              
              
SET NOCOUNT ON              
              
SET @varEmployersID = CAST(@intEmployersID as varchar)              
              
SET @dteFirstDate = CAST(DATEPART(mm,GETDATE()) as varchar) + '/1/' + CAST(DATEPART(yyyy,GETDATE()) as varchar)              
SET @dte15thDate = CAST(DATEPART(mm,GETDATE()) as varchar) + '/15/' + CAST(DATEPART(yyyy,GETDATE()) as varchar)              
SET @dteLastDate = DATEADD(mm,1,GETDATE())              
SET @dteLastDate = CAST(DATEPART(mm,@dteLastDate) as varchar) + '/1/' + CAST(DATEPART(yyyy,@dteLastDate) as varchar)              
SET @dteLastDate = DATEADD(day,-1,@dteLastDate)              
              
/** Check to see if we are dealing with a specific location / or all locations **/              
IF @varLocationCode IS NULL              
 BEGIN              
  /*******************************              
   ALL Locations               
  ********************************/               
  SELECT  Field1 as [Division],              
    Field2 as [SSN],              
    Field3 as [Last Name],               
    Field4 as [First Name],              
    Field5 as [Middle Name],              
    Field6 as [Coverage Change Date],              
    Field7 as [Product],              
    Field8 as [Option],              
    Field9 as [Coverage Level],              
    Field10 as [Monthly Premium],              
    Field11 as [Volume]             
                
  FROM  DataIOGeneric             
            
  WHERE  mapJobID = @intJobID AND Field1 IS NOT NULL              
            
  ORDER BY               
    Field3,              
    Field4,               
    Field2,               
    Field7             
               
 END              
ELSE              
 BEGIN              
               
  /*******************************              
   Specified Locations               
  ********************************/               
  SELECT  Field1 as [Division],              
    Field2 as [SSN],              
    Field3 as [Last Name],               
    Field4 as [First Name],              
    Field5 as [Middle Name],              
    Field6 as [Coverage Change Date],              
    Field7 as [Product],              
    Field8 as [Option],              
    Field9 as [Coverage Level],              
    Field10 as [Monthly Premium],              
    Field11 as [Volume]            
                 
  FROM  DataIOGeneric               
              
  WHERE  mapJobID = @intJobID AND Field1 = @varLocationCode AND Field1 IS NOT NULL               
            
  ORDER BY               
    Field3,              
    Field4,               
    Field2,               
    Field7             
              
 END              
              
              
/* Print 5 Blank Lines - we will do since FileCreator will print a Header also */              
SELECT TOP 2 '' AS ' '          
FROM sysobjects --using sysobjects here since the name will not change and there will be more than 4 records here              
              
/* Do the Totals */              
CREATE TABLE #tmpTotals              
 (              
 [ProcessOrder]  int,              
 [Division]   varchar(30),              
 [Product]    varchar(100),              
 [Option]   varchar(100),              
 [Lives]    int,              
 [Monthly Premium] decimal(18,2),              
 [Volume]    decimal(18,2)              
 )              
              
IF @varLocationCode IS NULL              
 BEGIN              
               
  INSERT INTO #tmpTotals              
  SELECT  1 as [ProcessOrder],              
    Field1 as [Division],              
    Field7 as [Product],              
    Field8 as [Option],               
    COUNT(*) as [Lives],              
    SUM(CAST(Field10 AS DECIMAL(12,2))) as [Monthly Premium],              
    SUM(CAST(Field11 AS DECIMAL(12,2))) as [Volume]              
                
  FROM  DataIOGeneric            
              
  WHERE  mapJobID = @intJobID AND Field1 IS NOT NULL            
  GROUP BY Field1, Field7, Field8                  
              
  INSERT INTO #tmpTotals              
  SELECT 2 as [ProcessOrder],              
    'Grand Total',              
    '',              
    '',              
    COUNT(*) as [Lives],              
    SUM(CAST(Field10 AS DECIMAL(12,2))) as [Monthly Premium],              
    SUM(CAST(Field11 AS DECIMAL(12,2))) as [Volume]              
                
  FROM  DataIOGeneric            
              
  WHERE  mapJobID = @intJobID AND Field1 IS NOT NULL             
              
  /**************************              
   Print the Results              
  **************************/              
  SELECT [Division],              
    [Product],              
    [Option],              
    [Lives],              
    [Monthly Premium],              
    [Volume]              
  FROM #tmpTotals              
  ORDER BY              
    [ProcessOrder],              
    [Product],              
    [Division],              
    [Option]              
                  
  /*Clear the Results */              
  DELETE              
  FROM #tmpTotals              
                
                
                
  /* Just Product / Option */              
  INSERT INTO #tmpTotals              
  SELECT  1 as [ProcessOrder],              
    '' as [Division],              
    Field7 as [Product],              
    Field8 as [Option],               
    COUNT(*) as [Lives],              
    SUM(CAST(Field10 AS DECIMAL(12,2))) as [Monthly Premium],              
    SUM(CAST(Field11 AS DECIMAL(12,2))) as [Volume]             
                
  FROM  DataIOGeneric            
               
  WHERE  mapJobID = @intJobID AND Field1 IS NOT NULL             
              
  GROUP BY Field7, Field8            
                  
              
  INSERT INTO #tmpTotals              
  SELECT 2 as [ProcessOrder],              
    'Grand Total',              
    '',              
    '',              
    COUNT(*) as [Lives],              
    SUM(CAST(Field10 AS DECIMAL(12,2))) as [Monthly Premium],              
    SUM(CAST(Field11 AS DECIMAL(12,2))) as [Volume]              
                
  FROM  DataIOGeneric            
               
  WHERE  mapJobID = @intJobID AND Field1 IS NOT NULL             
              
  /**************************              
   Print the Results              
  **************************/              
  SELECT [Division],              
    [Product],              
    [Option],              
    [Lives],              
    [Monthly Premium],          
    [Volume]              
  FROM #tmpTotals              
  ORDER BY              
    [ProcessOrder],              
    [Product],              
    [Option]              
                  
                  
  /*Clear the Results */              
  DELETE              
  FROM #tmpTotals              
              
  INSERT INTO #tmpTotals              
  SELECT  1 as [ProcessOrder],              
    Field1 as [Division],              
    '' as [Product],              
    '' as [Option],               
    COUNT(*) as [Lives],              
    SUM(CAST(Field10 AS DECIMAL(12,2))) as [Monthly Premium],     
    SUM(CAST(Field11 AS DECIMAL(12,2))) as [Volume]             
                 
  FROM  DataIOGeneric            
              
  WHERE  mapJobID = @intJobID AND Field1 IS NOT NULL    
      
  GROUP BY Field1                 
              
  INSERT INTO #tmpTotals              
  SELECT 2 as [ProcessOrder],              
    'Grand Total',              
    '',              
    '',              
    COUNT(*) as [Lives],              
    SUM(CAST(Field10 AS DECIMAL(12,2))) as [Monthly Premium],              
    SUM(CAST(Field11 AS DECIMAL(12,2))) as [Volume]            
                
  FROM  DataIOGeneric            
              
  WHERE  mapJobID = @intJobID AND Field1 IS NOT NULL             
              
  /**************************              
   Print the Results              
  **************************/              
  SELECT [Division],              
    [Product],              
    [Option],              
    [Lives],              
    [Monthly Premium],              
    [Volume]              
  FROM #tmpTotals              
  ORDER BY              
    [ProcessOrder],              
    [Division]              
                  
  /*Clear the Results */              
  DELETE              
  FROM #tmpTotals              
                
 END              
ELSE              
 BEGIN              
               
  INSERT INTO #tmpTotals              
  SELECT  1 as [ProcessOrder],              
    Field1 as [Division],              
    Field7 as [Product],              
    Field8 as [Option],               
    COUNT(*) as [Lives],              
    SUM(CAST(Field10 AS DECIMAL(12,2))) as [Monthly Premium],              
    SUM(CAST(Field11 AS DECIMAL(12,2))) as [Volume]             
                
  FROM  DataIOGeneric              
              
  WHERE  mapJobID = @intJobID AND Field1 = @varLocationCode AND Field1 IS NOT NULL              
                
  GROUP BY Field1, Field7, Field8              
                  
                  
  INSERT INTO #tmpTotals              
  SELECT  2 as [ProcessOrder],              
    'Grand Total',              
    '',              
    '',              
    COUNT(*) as [Lives],              
    SUM(CAST(Field10 AS DECIMAL(12,2))) as [Monthly Premium],              
    SUM(CAST(Field11 AS DECIMAL(12,2))) as [Volume]             
                 
  FROM  DataIOGeneric            
              
  WHERE  mapJobID = @intJobID AND Field1 = @varLocationCode AND Field1 IS NOT NULL             
              
  /**************************              
   Print the Results              
  **************************/              
  SELECT [Division],              
    [Product],              
    [Option],              
    [Lives],              
    [Monthly Premium],              
    [Volume]              
  FROM #tmpTotals              
  ORDER BY              
    [ProcessOrder],              
    [Product],              
    [Division],              
    [Option]              
                  
 END              
              
DROP TABLE #tmpTotals              
              
              
               
IF @@ERROR != 0               
 BEGIN              
  SET @intError = 1              
              
  GOTO ERRORHANDLER              
 END              
              
RETURN              
              
ERRORHANDLER:              
 --Get the SP Name from the SysObjects Table              
 SELECT @varSPName = Name              
 FROM SysObjects              
 WHERE ID = @@PROCID              
              
 -- Store the Error Message in the var              
 SELECT @varMessage =               
  CASE @intError              
   WHEN 1 THEN 'Error There was a Problem Truncating the BAFF Tables'              
   WHEN 2 THEN 'Error There was a Problem Deleting the specified Employer in the BAFF Tables'              
   END              
              
 --This will Raise the Error with the SP Name :: Error Message Set Above              
 SET @varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')              
 RAISERROR(@varMessage, 16, 1)              
              
 RETURN 