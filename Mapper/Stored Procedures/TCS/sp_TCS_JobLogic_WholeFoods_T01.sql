CREATE PROCEDURE stage.sp_TCS_JobLogic_WholeFoods_T01 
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
Purpose : This Proc will run job-specific logic for the TCS feed for WholeFoods 
 
Inputs  :   ClientID 
   JobID 
   TestMode 
   AuditMode 
   TrackChanges 
 
Returns :   None 
 
Authors : Jay Buckley   11/01/2011 
 
History:  P Killalea 04/04/2012 
   Removed TDI Coverage Code as per QC: 158873 

   Seamus Cunningham 10/Dec/2014 QC: 198707 
	 - Product Code changed from SI-STD 0469 to STD 0031 
	 - Policy Number changed from SI 79727 to STD 467873 
     - Changes to the PEG & Choice Fields (STD Coverage) 
 
   Celeste Lamoureux 08/05/2015 as per QC: 203735
     - Use the mapJobDataConfig for Division mappings instead of CARWholeFoodsT01DivisionMapping 
 
   Gopala 4/3/2017 QC # 207370
   WF is terming the STD policy number 467873 product code 31 effective 4/1 and is not able to remove the STD records. 
   They are keeping the LTD and DBL products.
   
   Jay 11/13/2020 TASK0475203
   Post-Tax Contribution needs to be updated to reflect "099999" rather than "100000" for LTD.  
 

 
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
 
 
SET @varStoredProc = 'sp_TCS_JobLogic_WholeFoods_T01' 
 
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
 
Declare @myRunDate as varchar(10) 
 
Set @myRunDate = REPLACE(CONVERT(varchar(10), @RunDate, 111),'/','') 
 
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/***************************************************************************** 
 TCS Mapping - Update Demo when Last Salary Change is blank 
******************************************************************************/ 
SET @varLogMsg = 'TCS Mapping - Update DEMO w/Last Salary Change' 
 
UPDATE Demo 
 
SET DateofLastSalaryChange = HireDate 
 
FROM DataIOTCSDemo Demo 
 
WHERE Demo.mapJobID = @intJobID and 
 DateofLastSalaryChange is NULL 
 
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
 
INSERT INTO DataIOTCSCoverage 
( 
  mapJobID 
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
 ,EmployeePostTaxContribution 
 ) 
 
---- STD Coverage 
-- QC # 207370
/**************************************************** 
QC: 198707 
 - Product Code changed from SI-STD 0469 to STD 0031 
 - Policy Number changed from SI 79727 to STD 467873 
 - Changes to the PEG & Choice Fields 
****************************************************/ 
/* 
SELECT DISTINCT 
  @intJobID          --mapJobID 
 ,@intJobRunLogID 
 ,0 
 ,@intSystemID 
 ,@intClientID 
 ,'03'          --RecordType 
 ,'330949695'        --CustomerNumber 
 ,D.Field4                                  --EEID 
 
  -- QC: 198707 ----------- 
 ,'0031'         --Product 
 ,'00467873'     --Policy 
 -------------------------
 
--  QC:  203735  -- 
-- ,IsNull (Car.Division,'0999')    --Division, 
 ,IsNull (Car.Field5,'0999')    --Division, 
 
-- QC: 198707 ----------- 
--  QC:  203735  -- 
-- ,Case When Car.Division IS NULL then '001' --PEG 
   ,Case When Car.Field5 IS NULL then '001' --PEG 
  Else 
  Case 
 When D.Field42 = '0001' then '001' 
 When D.Field42 = '0002' then '002' 
  End 
  End 
 ,'01'          --Choice 
 /************************************** 
 ,'001'          --PEG 
 ,Case When Car.Division IS NULL then '99'  --Choice 
 else Substring(D.Field42, 3, 4) 
 End 
 ***************************************/ 
 ------------------------- 
 
 ,Case When SUBSTRING(D.Field38, 5, 4) < '2012' then '01/01/2012' 
 Else 
 SUBSTRING(D.Field38, 1, 2) + '/'   --EffectiveDateofEmployeeCoverage 
 + SUBSTRING(D.Field38, 3, 2) + '/' 
 + SUBSTRING(D.Field38, 5, 4) 
 End 
 ,SUBSTRING(D.Field39, 1, 2) + '/'   --Coverage Termination Date 
 + SUBSTRING(D.Field39, 3, 2) + '/' 
 + SUBSTRING(D.Field39, 5, 4) 
 ,REPLACE(REPLACE(STR((CONVERT    --Earnings 
 (MONEY,D.Field29,2)/5200),9,2),'.',''),' ','0') 
 ,'WK '          --EarningsPeriod 
 ,'100000'         --EmployeePostTaxContribution 
 
FROM 
 DataIOGeneric_5 D 
 --  QC:  203735  -- 
 /* 
   Left Outer Join CARWholeFoodsT01DivisionMapping Car 
    ON Car.mapJobID = D.mapJobID 
   and Car.Product = '0031' 
   and Car.ReportNumber = D.Field40 
   and Car.SubCode = D.Field41 
 */
 
  Left Outer Join mapJobDataConfig Car 
   ON Car.mapJobID = D.mapJobID 
  and car.mapJobDataConfigDetailID = '63' 
  and car.ActiveConfiguration = 1
  and car.mapClientID = d.mapClientID 
  and Car.Field1 = '0031' 
  and Car.Field3 = D.Field40 
  and Car.Field4 = D.Field41 
 
WHERE 
 D.mapClientID = @intClientID and 
 D.mapJobID = @intJobID and 
 D.Field38 is not NULL and 
 SUBSTRING(D.Field38, 5, 4) + SUBSTRING(D.Field38, 1, 2) + SUBSTRING(D.Field38, 3, 2) 
--- <= '20120201' AND      --- for testing 
 <= @myRunDate AND 
 (D.Field39 is NULL or 
 SUBSTRING(D.Field39, 5, 4) + SUBSTRING(D.Field39, 1, 2) + SUBSTRING(D.Field39, 3, 2) 
 > @myRunDate) AND 
 D.Field22 <> 'HI' 
 
---- LTD Coverage 
UNION 
*/ 
SELECT DISTINCT 
  @intJobID         --mapJobID 
 ,@intJobRunLogID 
 ,0 
 ,@intSystemID 
 ,@intClientID 
 ,'03'          --RecordType 
 ,'330949695'        --CustomerNumber 
 ,D.Field4 
 ,'0038'         --Product 
 ,'00079728'        --Policy 
--  QC:  203735 -- 
-- ,IsNull (Car.Division,'0999')    --Division, 
 ,IsNull (Car.Field5,'0999')    --Division, 
-- ,Case When Car.Division IS NULL then '999' --PEG 
 ,Case When Car.Field5 IS NULL then '999' --PEG 
 Else 
  Case When D.Field53 = '0002' then '003' 
   When D.Field53 = '0001' then '004' 
  End 
  End 
 ,'01'          --Choice 
 ,Case When SUBSTRING(D.Field49, 5, 4) < '2012' then '01/01/2012' 
  Else 
 SUBSTRING(D.Field49, 1, 2) + '/'   --EffectiveDateofEmployeeCoverage 
 + SUBSTRING(D.Field49, 3, 2) + '/' 
 + SUBSTRING(D.Field49, 5, 4) 
 End 
 ,SUBSTRING(D.Field50, 1, 2) + '/'   --Coverage Termination Date 
 + SUBSTRING(D.Field50, 3, 2) + '/' 
 + SUBSTRING(D.Field50, 5, 4) 
 ,REPLACE(REPLACE(STR((CONVERT    --Earnings 
 (MONEY,D.Field29,2)/1200),9,2),'.',''),' ','0') 
 ,'MO '          --EarningsPeriod 
 ---,'100000'         --EmployeePostTaxContribution Jay commented this out 11/13/2020
 ,'099999'         --EmployeePostTaxContribution --- Jay added 11/13/2020
 
FROM 
 DataIOGeneric_5 D 
--  QC:  203735 -- 
/* 
  Left Outer Join CARWholeFoodsT01DivisionMapping Car 
   ON Car.mapJobID = D.mapJobID 
  and Car.Product = '0038' 
  and Car.ReportNumber = D.Field51 
  and Car.SubCode = D.Field52 
*/ 
 
  Left Outer Join mapJobDataConfig Car 
   ON Car.mapJobID = D.mapJobID 
  and car.mapJobDataConfigDetailID = '63' 
  and car.ActiveConfiguration = 1
  and car.mapClientID = d.mapClientID 
  and Car.Field1 = '0038' 
  and Car.Field3 = D.Field51 
  and Car.Field4 = D.Field52 
 
WHERE 
 D.mapClientID = @intClientID and 
 D.mapJobID = @intJobID and 
 D.Field49 is not NULL and 
 SUBSTRING(D.Field49, 5, 4) + SUBSTRING(D.Field49, 1, 2) + SUBSTRING(D.Field49, 3, 2) 
 <= @myRunDate AND 
 (D.Field50 is NULL or 
 SUBSTRING(D.Field50, 5, 4) + SUBSTRING(D.Field50, 1, 2) + SUBSTRING(D.Field50, 3, 2) 
 > @myRunDate) AND 
 D.Field22 <> 'HI' 
 
---- DBL Coverage 
UNION 
 
SELECT DISTINCT 
  @intJobID        --mapJobID 
 ,@intJobRunLogID 
 ,0 
 ,@intSystemID 
 ,@intClientID 
 ,'03'         --RecordType 
 ,'330949695'       --CustomerNumber 
 ,D.Field4                              --EEID 
 ,'0008'        --Product 
 ,'00079730'       --Policy 
--  QC:  203735  -- 
-- ,IsNull (Car.Division,'0999')   --Division 
 ,IsNull (Car.Field5,'0999')   --Division 
 ,'001'         --PEG 
 ,'01'         --Choice 
 ,Case When SUBSTRING(D.Field38, 5, 4) < '2012' then '01/01/2012' 
  Else 
 SUBSTRING(D.Field38, 1, 2) + '/'  --EffectiveDateofEmployeeCoverage 
 + SUBSTRING(D.Field38, 3, 2) + '/' 
 + SUBSTRING(D.Field38, 5, 4) 
 End 
 ,SUBSTRING(D.Field39, 1, 2) + '/'  --Coverage Termination Date 
 + SUBSTRING(D.Field39, 3, 2) + '/' 
 + SUBSTRING(D.Field39, 5, 4) 
 ,'00000000 '       --Earnings 
 ,'WK '         --EarningsPeriod 
 ,'042000'        --EmployeePostTaxContribution 
 
FROM 
 DataIOGeneric_5 D 
--  QC:  203735  -- 
/* 
 Left Outer Join CARWholeFoodsT01DivisionMapping Car 
  ON Car.mapJobID = D.mapJobID 
 and Car.Product = '0008' 
 and Car.ReportNumber = D.Field40 
 and Car.SubCode = D.Field41 
*/ 
 
 Left Outer Join mapJobDataConfig Car 
  ON Car.mapJobID = D.mapJobID 
 and car.mapJobDataConfigDetailID = '63' 
 and car.ActiveConfiguration = 1
 and car.mapClientID = d.mapClientID 
 and Car.Field1 = '0008' 
 and Car.Field3 = D.Field40 
 and Car.Field4 = D.Field41 
 
WHERE 
 D.mapClientID = @intClientID and 
 D.mapJobID = @intJobID and 
 D.Field38 is not NULL and 
 SUBSTRING(D.Field38, 5, 4) + SUBSTRING(D.Field38, 1, 2) + SUBSTRING(D.Field38, 3, 2) 
 <= @myRunDate AND 
 (D.Field39 is NULL or 
 SUBSTRING(D.Field39, 5, 4) + SUBSTRING(D.Field39, 1, 2) + SUBSTRING(D.Field39, 3, 2) 
 > @myRunDate) AND 
 D.Field22 = 'NY' 
 
---- TDI Coverage 
--UNION 
------------------  QC:  203735  ----------------- 
-- note:  since this section is commented out   --
--        it has not been updated for QC203735  -- 
-------------------------------------------------- 
 
--SELECT DISTINCT 
--  @intJobID       --mapJobID 
-- ,@intJobRunLogID 
-- ,0 
-- ,@intSystemID 
-- ,@intClientID 
-- ,'03'         --RecordType 
-- ,'330949695'       --CustomerNumber 
-- ,D.Field4                              --EEID 
-- ,'0045'        --Product 
-- ,'00079731'       --Policy 
-- ,IsNull (Car.Division,'0999')  --Division, 
-- ,'001'         --PEGroup 
-- ,'01'         --Choice 
-- ,Case When SUBSTRING(D.Field38, 5, 4) < '2012' then '01/01/2012' 
--  Else 
-- SUBSTRING(D.Field38, 1, 2) + '/'  --EffectiveDateofEmployeeCoverage 
-- + SUBSTRING(D.Field38, 3, 2) + '/' 
-- + SUBSTRING(D.Field38, 5, 4) 
-- End 
-- ,SUBSTRING(D.Field39, 1, 2) + '/'  --Coverage Termination Date 
-- + SUBSTRING(D.Field39, 3, 2) + '/' 
-- + SUBSTRING(D.Field39, 5, 4) 
-- ,'00000000'       --Earnings 
-- ,'WK '         --EarningsPeriod 
-- ,'099999'        --EmployeePostTaxContribution 
 
--FROM 
-- DataIOGeneric_5 D 
-- Left Outer Join CARWholeFoodsT01DivisionMapping Car 
--  ON Car.mapJobID = D.mapJobID 
-- and Car.Product = '0045' 
-- and Car.ReportNumber = D.Field40 
-- and Car.SubCode = D.Field41 
 
--WHERE 
-- D.mapClientID = @intClientID and 
-- D.mapJobID = @intJobID and 
-- D.Field38 is not NULL and 
-- SUBSTRING(D.Field38, 5, 4) + SUBSTRING(D.Field38, 1, 2) + SUBSTRING(D.Field38, 3, 2) 
-- <= @myRunDate AND 
-- (D.Field39 is NULL or 
-- SUBSTRING(D.Field39, 5, 4) + SUBSTRING(D.Field39, 1, 2) + SUBSTRING(D.Field39, 3, 2) 
-- > @myRunDate) AND 
-- D.Field22 = 'HI' 
 
--EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
/***************************************************************************** 
 TCS Mapping - Update Demo to remove these records when no coverage 
******************************************************************************/ 
SET @varLogMsg = 'TCS Mapping - Update DEMO w/mapErroCode wo Coverage' 
 
UPDATE Demo 
 
SET mapErrorCode = 1 
 
FROM DataIOTCSDemo Demo 
 Left JOIN DataIOTCSCoverage C 
  ON Demo.mapJobID = C.mapJobID 
  AND Demo.EmployeeID = C.EmployeeID 
 
WHERE Demo.mapJobID = @intJobID and 
 C.EmployeeID is NULL 
 
IF @@ERROR != 0 
 BEGIN 
  SET  @intError = 1 
  GOTO  ERRORHANDLER 
 END 
 
EXEC sp_dp_LogDataProcessorState    @intJobID, @intJobRunLogID, 0, @varStoredProc, @varLogMsg 
 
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
