CREATE PROCEDURE [STAGE].[sp_TCS_JobLogic_SevenEleven_T01_TEST]                    
(                      
 @intEmployersID   as int,                       
 @intJobsID      as int,                      
 @intLogLoadID    as int,                      
 @intTestMode    as int,          
 @intAuditMode  as int,                    
 @intTrackChanges as int                    
)                      
                    
AS 

/******************************************************************                    
Purpose : This Proc will run job-specific logic for Seven Eleven                   
                    
Inputs  : EmployersID                    
   JobID                    
   LoadLogID                    
   TestMode                    
                     
Returns :   None                    
                    
Authors : G Finn  QC98938  09/17/2010                    
                    
History:  P Killalea QC#198130 12/12/2014        
    Updated much logic outlined in comments with QC number       
      
       P Killalea 02/04/2015  
 Added logic to handle STD Coverage codes of 4 per updated requirements document               
     
 Updates: per QC207648 S Cunningham 10/10/2017                 

Notes:                      
                    
Sample:                    
                    
DECLARE @intEmployersID  int                    
DECLARE @intJobsID   int                    
DECLARE @intLogLoadID  int                    
DECLARE @intTestMode  int                    
                    
SET  @intEmployersID  = 20012                    
SET  @intJobsID    = 1420                    
SET  @intLogLoadID   = -1                    
SET  @intTestMode   = 1                    
                    
EXEC  [dbo].[sp_TCS_JobLogic_SevenEleven_T01]    @intEmployersID,                     
               @intJobsID,                    
               @intLogLoadID,                    
               @intTestMode                 
*******************************************************************/                    
                    
DECLARE @intError   int                    
DECLARE @varMessage   varchar(255)                    
DECLARE @varSPName   varchar(50)                    
DECLARE @varStoredProc  varchar(200)                    
DECLARE @varLogMsg   varchar(200)                    
          
DECLARE @varCustomerNumber varchar(255)                    
          
SET NOCOUNT ON                    
                    
/*************************************************************************
Get Stored Proc Name 
*************************************************************************/     
SET @varStoredProc = OBJECT_NAME(@@PROCID)             
          
/*************************************************************************
Get TCS_CustomerNumber From Job Reg, set to Default if Null 
Note: SevenEleven CustomerNumber =  330348933
*************************************************************************/              
EXEC sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'TCS_CustomerNumber',@varCustomerNumber OUTPUT           
Set @varCustomerNumber = ISNULL(@varCustomerNumber,'330348933')  

SET @varLogMsg = 'TCS_CustomerNumber: ' + @varCustomerNumber    
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/********************************************************************************************************************************
NOTE: 

00467775 - NJ TDB product 0043 for all emplooyees with a work state of NJ. 
00467566 - SI STD product 0469 and coverage record would only be created for all employees with an STD coverage code of 2 or 3; 
00530432 - STD product 0031 and coverage records would be created for employees that have STD coverage code of 1, 2 or 4 
00590140 - STD DBL for employees who have a work state of NY ,

LTD Coverage code  
	1= Policy # 0530432, Product 015 PEG 001, 
	2= Policy # 0530432, Product 015 PEG 002 
	and if annual Earnings is greater than $115,380 then also build a coverage record for policy 00580784, 
	product 038, PEG 001  N = No LTD coverage.

*********************************************************************************************************************************************************************************/

DECLARE @intFileLoadLogID INT = @intLogLoadID

/********************************************************************************************
Get LoadLogId For FML File
********************************************************************************************/
SET @varLogMsg = 'Get LoadLogId For FML File'  

Declare @FMLFile_LoadLogId as int 

Declare @FML_File_Name as varchar(250) 
EXEC sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'Load_FML_File_Name',@FML_File_Name OUTPUT 

Set @FMLFile_LoadLogId = 
(Select Distinct D.mapFileLoadLogId
From DataInGeneric D
Inner Join mapFileLoadLog L
On D.mapJobsId = L.mapJobsId
	And D.mapFileLoadLogId = L.mapFileLoadLogId
	And L.FileName like '%' + @FML_File_Name + '%'
Where D.mapjobsid = @intJobsID 
)

SET @varLogMsg = @varLogMsg+ '(' + @FML_File_Name + '): ' + cast(@FMLFile_LoadLogId as varchar)

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/********************************************************************************************
Get LoadLogId For TCS File
********************************************************************************************/
SET @varLogMsg = 'Get LoadLogId For TCS File'  

Declare @TCSFile_LoadLogId as int 

Declare @TCS_File_Name as varchar(250) 
EXEC sp_mapGetDBRegValue @intEmployersID,@intJobsID, 'Load_TCS_File_Name',@TCS_File_Name OUTPUT  

Set @TCSFile_LoadLogId = 
(Select Distinct D.mapFileLoadLogId
From DataInGeneric D
Inner Join mapFileLoadLog L
On D.mapJobsId = L.mapJobsId
	And D.mapFileLoadLogId = L.mapFileLoadLogId
	And L.FileName like '%' + @TCS_File_Name + '%'
Where D.mapjobsid = @intJobsID 
)

SET @varLogMsg = @varLogMsg + '(' + @TCS_File_Name + '): ' + cast(@TCSFile_LoadLogId as varchar)

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/********************************************************************************************
Build TempTable to Store Division Reference Mapping From FML File
********************************************************************************************/
SET @varLogMsg = 'Build Division Reference Temp Table'  

Select Distinct D.Field4 as SSN, D.Field32 as Market, D.Field33 as Store, C.Field2 as Division, C.Field4 as ReportGroupName, C.Field5 as ZONE
into #TempDivisionREF
From DataInGeneric D
Left Join mapJobDataConfig C
On C.MapJobID = D.MapJobsID
and C.mapJobDataConfigDetailID = 149
and Right('00000' + Cast(C.Field1 as VarChar),5) = D.Field32
and C.Field3 = D.Field33  
where 
	D.MapJobsID = @intJobsID
	And D.mapFileLoadLogID = @FMLFile_LoadLogId

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/********************************************************************************************
Dynamic Mapping: DataOutTCSDemo
********************************************************************************************/
SET @varLogMsg = 'Mapping: DataOutTCSDemo'  

INSERT INTO DataOutTCSDemo
(
	 mapEmployersID
	,mapJobsID
	,mapFileLoadLogID
	,RecordType
	,CustomerNumber
	,EmployeeID
	,EmployeeIDType
	,EmployeeFirstName
	,EmployeeLastName
	,StreetAddress1
	,StreetAddress2
	,City
	,ResidenceStateProvince
	,PostalCode
	,CountryCode
	,WorkStateProvince
	,DateofBirth
	,Gender
	,MaritalStatus
	,Occupation
	,HireDate
	,EmploymentStatus
	,WeeklyScheduledWorkHours
	,DateofLastSalaryChange
	,AccommodatesRestrictions
	,SickPayHours
	,EmployeeTaxpayerID
	,OriginalHireDate
)

SELECT DISTINCT 
	 @intEmployersID
	,@intJobsID
	,@intFileLoadLogID
	,'02'
	,@varCustomerNumber
	,ISNULL(DI2.Field27 + '-','') + DI.Field21
	,'EEID'
	,DI.Field7
	,DI.Field6
	,DI.Field8
	,DI.Field9
	,DI.Field10
	,DI.Field11
	,DI.Field12
	,DI.Field13
	,DI.Field23
	,SUBSTRING(DI.Field19, 1, 2) + '/' + SUBSTRING(DI.Field19, 3, 2) + '/' + SUBSTRING(DI.Field19, 5, 4)
	,DI.Field17
	,CASE
  WHEN DI.Field18 = 'M' THEN 'MAR'
  WHEN DI.Field18 = 'S' THEN 'SGL'
  WHEN DI.Field18 = 'D' THEN 'DIV'
  WHEN DI.Field18 = 'W' THEN 'WID'
  ELSE 'UNK'
END
	,DI.Field27
	,SUBSTRING(DI.Field26, 1, 2) + '/' + SUBSTRING(DI.Field26, 3, 2) + '/' + SUBSTRING(DI.Field26, 5, 4)
	,'ACT'
	,REPLACE(STR(ISNULL(DI.Field29,0)*100,5),' ' ,0)
	,CASE
WHEN DATEDIFF(dd,'01/01/' + STR(DATEPART(yy,GetDate()),4),SUBSTRING(DI.Field26, 1, 2) + '/' + SUBSTRING(DI.Field26, 3, 2) + '/' + SUBSTRING(DI.Field26, 5, 4)) >1 THEN
SUBSTRING(DI.Field26, 1, 2) + '/' + SUBSTRING(DI.Field26, 3, 2) + '/' + SUBSTRING(DI.Field26, 5, 4)
ELSE
'01/01/' + STR(DATEPART(yy,GetDate()),4)
END
	,'Y'
	,'000000'
	,DI.Field4
	,SUBSTRING(DI.Field31, 1, 2) + '/' + SUBSTRING(DI.Field31, 3, 2) + '/' + SUBSTRING(DI.Field31, 5, 4)

FROM DataInGeneric DI 

	LEFT JOIN DataInGeneric DI2 
		ON  DI2.mapJobsID=DI.mapJobsId 
		AND DI2.Field23 = DI.Field21 
		AND DI2.mapFileLoadLogID = @TCSFile_LoadLogId
WHERE	
	DI.mapJobsID = @intJobsID AND DI.Field5='02' 
	AND DI.mapFileLoadLogId = @FMLFile_LoadLogId

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/********************************************************************************************
Dynamic Mapping DataOutTCSFMLA1 
********************************************************************************************/
SET @varLogMsg = 'Mapping: DataOutTCSFMLA1'  


INSERT INTO DataOutTCSFMLA1
(
	 mapEmployersID
	,mapJobsID
	,mapFileLoadLogID
	,RecordType
	,CustomerNumber
	,EmployeeID
	,EmployeeHomePhone
	,EmployeeWorkPhone
)

SELECT DISTINCT 
	 @intEmployersID
	,@intJobsID
	,@intFileLoadLogID
	,'05'
	,@varCustomerNumber
	,ISNULL(DI2.Field27 + '-','') + DI.Field21
	,CASE WHEN DI.Field15='0000000000' THEN '9999999999'
	ELSE ISNULL(DI.Field15,'9999999999')
	END, DI.Field16

FROM DataInGeneric DI 

	LEFT JOIN DataInGeneric DI2 
		ON  DI2.mapJobsID=DI.mapJobsId 
		AND DI2.Field23 = DI.Field21 
		AND DI2.mapFileLoadLogID = @TCSFile_LoadLogId

WHERE	
	DI.mapJobsID = @intJobsID AND DI.Field5='02' 
	AND DI. mapFileLoadLogId = @FMLFile_LoadLogId

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/********************************************************************************************
Dynamic Mapping DataOutTCSFMLA2
********************************************************************************************/
SET @varLogMsg = 'Mapping: DataOutTCSFMLA2'      

INSERT INTO DataOutTCSFMLA2
(
	 mapEmployersID
	,mapJobsID
	,mapFileLoadLogID
	,RecordType
	,CustomerNumber
	,EmployeeID
	,EmployeeWorkCity
	,HoursWorkedInPast12Months
	,SalaryorHourlyWageIndicator
	,WorkOnSunday
	,WorkOnMonday
	,WorkOnTuesday
	,WorkOnWednesday
	,WorkOnThursday
	,WorkOnFriday
	,WorkOnSaturday
	,DoDaysOffChangeDuringLeave
	,EmployeeJobTitle
	,OfficeName
	,ReportingGroup
)

SELECT DISTINCT 
	 @intEmployersID
	,@intJobsID
	,@intFileLoadLogID
	,'06'
	,@varCustomerNumber
	,ISNULL(DI2.Field27 + '-','') + DI.Field21
	,DI.Field23
	,ISNULL(RIGHT(DI.Field28,6),'000000')
	,DI.Field25
	,CASE 
WHEN LEFT(DI.Field30,1)='S' THEN 'Y' 
ELSE 'N' 
END

	,CASE 
WHEN CHARINDEX('M',DI.Field30)>0 THEN 'Y' 
ELSE 'N' 
END

	,CASE 
WHEN CHARINDEX('MT',DI.Field30)>0 THEN 'Y' 
ELSE 'N' 
END

	,CASE 
WHEN CHARINDEX('W',DI.Field30)>0 THEN 'Y' 
ELSE 'N' 
END

	,CASE 
WHEN CHARINDEX('WT',DI.Field30)>0 THEN 'Y' 
ELSE 'N' 
END

	,CASE 
WHEN CHARINDEX('F',DI.Field30)>0 THEN 'Y' 
ELSE 'N' 
END

	,CASE 
WHEN RIGHT(DI.Field30,1)='S' THEN 'Y' 
ELSE 'N' 
END

	,'N'
	,DI.Field27
	,ISNULL(Div.ReportGroupName,'DEFAULT')				-- OfficeName
	,REPLACE(STR(ISNULL(Div.Division,999),6),' ', '0')	-- ReportingGroup

FROM	DataInGeneric DI 

	LEFT JOIN DataInGeneric DI2 
		ON  DI2.mapJobsID=DI.mapJobsId 
		AND DI2.Field23 = DI.Field21 
		AND DI2.mapFileLoadLogID = @TCSFile_LoadLogId
	
	Left Join #TempDivisionREF Div 
		On Div.SSN = DI.Field4

WHERE	
	DI.mapJobsID = @intJobsID AND DI.Field5='02' 
	AND DI. mapFileLoadLogId = @FMLFile_LoadLogId

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/********************************************************************************************
Dynamic Mapping DataOutTCSHeader
********************************************************************************************/
SET @varLogMsg = 'Mapping: DataOutTCSHeader'             
  
 
INSERT INTO DataOutTCSHeader
(
	 mapEmployersID
	,mapJobsID
	,mapFileLoadLogID
	,RecordType
	,ProcessDateTime
	,CustomerNumber
	,CustomerName
	,EnrollmentType
)
SELECT DISTINCT 
	 @intEmployersID
	,@intJobsID
	,@intFileLoadLogID
	,'01'
	,CONVERT(varchar(26), CURRENT_TIMESTAMP, 121) + '000'
	,@varCustomerNumber
	,'Seven-Eleven'
	,'1'
FROM	DataInGeneric DI
WHERE	mapJobsID = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/********************************************************************************************
Dynamic Mapping: DataOutTCSTrailer
********************************************************************************************/
SET @varLogMsg = 'Mapping: DataOutTCSTrailer'             
           
INSERT INTO DataOutTCSTrailer
(
	 mapEmployersID
	,mapJobsID
	,mapFileLoadLogID
	,RecordType
	,CustomerNumber
)
SELECT DISTINCT 
	 @intEmployersID
	,@intJobsID
	,@intFileLoadLogID
	,'99'
	,@varCustomerNumber
FROM	DataInGeneric DI
WHERE	mapJobsID = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR  

/*****************************************************************************                    
 TCS Mapping - STD Coverage Record Mapping                   
******************************************************************************/        

SET @varLogMsg = 'TCS Mapping - STD Coverage Record Mapping'             
          

-----------------------------------------------------------------------------------------------     
--00530432 - STD product 0031 and coverage records would be created for employees that have STD coverage code of 1, 2 or 4   

INSERT INTO DataOutTCSCoverage          
(          
  mapEmployersID          
 ,mapJobsID          
 ,RecordType          
 ,CustomerNumber          
 ,EmployeeID          
 ,Product          
 ,Policy          
 ,Division          
 ,PolicyEligibilityGroupClass          
 ,Choice          
 ,EffectiveDateofEmployeeCoverage          
 ,Earnings          
 ,EarningsPeriod          
 ,EmployeePostTaxContribution            
)          

SELECT DISTINCT          
  @intEmployersID                      --mapEmployersID          
 ,@intJobsID                        --mapJobsID          
 ,'03'                         --RecordType          
 ,@varCustomerNumber                 --CustomerNumber          
 ,CASE          
  WHEN Field27 IS NULL THEN  DI.Field23          
  ELSE DI.Field27 + '-' + DI.Field23          
 END                                 
 ,'0031'       --Product          
 ,'00530432'                        --Policy          
																																				
 --,REPLACE(STR(DI.Field22,4),' ','0')      as Division            --Division, 
   
 ,REPLACE(STR(isNull(Div.Division,999),4),' ','0')                 --Division, 
	        
 ,CASE                         --PolicyEligibilityGroupClass          
  WHEN DI.Field36 = '1' THEN '001'         
  WHEN DI.Field36 = '4' THEN '002' -- PK added line per updated requirements (02/04/2015)  
--------------------------------------------------------------------------------------------        
--Updated by SM 12/12/2014 QC#198130          
  ELSE '003'         
--------------------------------------------------------------------------------------------         
  END                       
 ,'01'                         --Choice          
 ,SUBSTRING(DI.Field38, 1, 2) + '/' + SUBSTRING(DI.Field38, 3, 2) + '/' + SUBSTRING(DI.Field38, 5, 4) --EffectiveDateofEmployeeCoverage          
 ,REPLACE(REPLACE(STR((CONVERT(MONEY,DI.Field34,2)/5200),9,2),'.',''),' ','0')       --Earnings          
 ,'WK'                         --EarningsPeriod          
 ,'100000'                        --EmployeePostTaxContribution          

FROM           
 DataInGeneric DI          
	
 Left Join #TempDivisionREF Div On 
	Div.SSN = DI.Field4

WHERE           
  DI.mapEmployersID = @intEmployersID          
  AND DI.mapJobsID = @intJobsID          
  AND DI.Field36 IN ('1','2','4') -- PK added 4 per updated requirements (02/04/2015)  
  AND DI. mapFileLoadLogId = @TCSFile_LoadLogId
 -----------------------------------------------------------------------------------------------          
--Added by SM 12/12/2014 QC#198130        
--00467566 - SI STD product 0469 and coverage record would only be created for all employees with an STD coverage code of 2 or 3;    

INSERT INTO DataOutTCSCoverage          
(          
  mapEmployersID          
 ,mapJobsID          
 ,RecordType          
 ,CustomerNumber          
 ,EmployeeID          
 ,Product          
 ,Policy          
 ,Division          
 ,PolicyEligibilityGroupClass          
 ,Choice          
 ,EffectiveDateofEmployeeCoverage          
 ,Earnings          
 ,EarningsPeriod          
 ,EmployeePostTaxContribution            
)         
 SELECT DISTINCT          
  @intEmployersID                      --mapEmployersID          
 ,@intJobsID                        --mapJobsID          
 ,'03'                         --RecordType          
 ,@varCustomerNumber                 --CustomerNumber          
 ,CASE          
  WHEN Field27 IS NULL THEN  DI.Field23          
  ELSE DI.Field27 + '-' + DI.Field23          
 END                                 
 ,'0469'                         --Product          
 ,'00467566'                        --Policy          
 --,REPLACE(STR(DI.Field22,4),' ','0')                  --Division    
  
  ,REPLACE(STR(isNull(Div.Division,999),4),' ','0')                 --Division, 
      
-- ,CASE                         --PolicyEligibilityGroupClass          
--  WHEN DI.Field36 = '1' THEN '001'          
--  ELSE '002'          
--  END                       
 ,'001'                         --PolicyEligibilityGroupClass          
 ,'01'                         --Choice          
 ,CASE                          --EffectiveDateofEmployeeCoverage          
 WHEN Field38 IS NULL THEN           
  CASE           
  WHEN DATEDIFF(DAY,'01/01/2015',SUBSTRING(DI.Field28, 1, 2) + '/' + SUBSTRING(DI.Field28, 3, 2) + '/' + SUBSTRING(DI.Field28, 5, 4)) > 0 THEN          
   SUBSTRING(DI.Field28, 1, 2) + '/' + SUBSTRING(DI.Field28, 3, 2) + '/' + SUBSTRING(DI.Field28, 5, 4)          
  ELSE          
   '01/01/2015'          
  END         
         
 WHEN CAST(SUBSTRING(Field38, 1, 2) + '/' + SUBSTRING(Field38, 3, 2) + '/' + SUBSTRING(Field38, 5, 4) AS DATE) < CAST('01/01/2015' AS DATE)      
 THEN '01/01/2015'      
 ELSE           
  SUBSTRING(DI.Field38, 1, 2) + '/' + SUBSTRING(DI.Field38, 3, 2) + '/' + SUBSTRING(DI.Field38, 5, 4)            
 END                           --EffectiveDateofEmployeeCoverage      
 ,REPLACE(REPLACE(STR((CONVERT(MONEY,DI.Field34,2)/5200),9,2),'.',''),' ','0')       --Earnings          
 --,'00000000'                         --Earnings  PK Commented 12/21        
 ,'WK' --EarningsPeriod          
 ,'000000'                         --EmployeePostTaxContribution          
FROM           
 DataInGeneric DI     

 Left Join #TempDivisionREF Div On 
	Div.SSN = DI.Field4
	     
WHERE           
  DI.mapEmployersID = @intEmployersID          
  AND DI.mapJobsID = @intJobsID          
  AND DI.Field36 IN ('2','3')    
  AND DI. mapFileLoadLogId = @TCSFile_LoadLogId        
--End Added by SM 12/12/2014        
-----------------------------------------------------------------------------------------------        
          
--00590140 - STD DBL for employees who have a work state of NY ,          
INSERT INTO DataOutTCSCoverage          
(          
  mapEmployersID          
 ,mapJobsID     
 ,RecordType     
 ,CustomerNumber          
 ,EmployeeID          
 ,Product          
 ,Policy          
 ,Division          
 ,PolicyEligibilityGroupClass          
 ,Choice          
 ,EffectiveDateofEmployeeCoverage          
 ,Earnings          
 ,EarningsPeriod          
 ,EmployeePostTaxContribution            
)          
SELECT DISTINCT          
  @intEmployersID                       --mapEmployersID          
 ,@intJobsID                         --mapJobsID          
 ,'03'                          --RecordType          
 ,@varCustomerNumber    --CustomerNumber          
 ,CASE          
   WHEN Field27 IS NULL THEN  DI.Field23          
   ELSE DI.Field27 + '-' + DI.Field23          
 END            
 ,'0008'                          --Product          
 ,'00590140'                         --Policy          
 --,REPLACE(STR(DI.Field22,4),' ','0')                   --Division PK Modified 12/12/2014 QC#198130        
 ,'0001'                   --Division        
 ,'001'                          --PolicyEligibilityGroupClass          
 ,'01'                          --Choice          
 ,CASE                          --EffectiveDateofEmployeeCoverage          
 WHEN Field38 IS NULL THEN           
  CASE           
  WHEN DATEDIFF(DAY,'01/01/2004',SUBSTRING(DI.Field28, 1, 2) + '/' + SUBSTRING(DI.Field28, 3, 2) + '/' + SUBSTRING(DI.Field28, 5, 4)) > 0 THEN          
   SUBSTRING(DI.Field28, 1, 2) + '/' + SUBSTRING(DI.Field28, 3, 2) + '/' + SUBSTRING(DI.Field28, 5, 4)          
  ELSE          
   '01/01/2004'          
  END          
 ELSE           
  SUBSTRING(DI.Field38, 1, 2) + '/' + SUBSTRING(DI.Field38, 3, 2) + '/' + SUBSTRING(DI.Field38, 5, 4)            
 END          
 ,REPLACE(REPLACE(STR((CONVERT(MONEY,DI.Field34,2)/5200),9,2),'.',''),' ','0')        --Earnings          
 ,'WK'                          --EarningsPeriod          
 ,'000000'                         --EmployeePostTaxContribution          
FROM           
 DataInGeneric DI     
 
 Left Join #TempDivisionREF Div On 
	Div.SSN = DI.Field4
	     
WHERE DI.mapEmployersID = @intEmployersID          
  AND DI.mapJobsID = @intJobsID          
  AND DI.Field25='NY'  
  AND DI. mapFileLoadLogId = @TCSFile_LoadLogId    
  
-----------------------------------------------------------------------------------------------          
--Added by SM 12/12/2014 QC#198130        
--00467775 - NJ TDB product 0043 for all emplooyees with a work state of NJ.     
INSERT INTO DataOutTCSCoverage          
(          
  mapEmployersID          
 ,mapJobsID          
 ,RecordType          
 ,CustomerNumber          
 ,EmployeeID          
 ,Product          
 ,Policy          
 ,Division          
 ,PolicyEligibilityGroupClass          
 ,Choice          
 ,EffectiveDateofEmployeeCoverage          
 ,Earnings          
 ,EarningsPeriod          
 ,EmployeePostTaxContribution            
)  
SELECT DISTINCT          
  @intEmployersID                       --mapEmployersID        
 ,@intJobsID                         --mapJobsID          
 ,'03'                          --RecordType          
 ,@varCustomerNumber                  --CustomerNumber          
 ,CASE          
   WHEN Field27 IS NULL THEN  DI.Field23          
   ELSE DI.Field27 + '-' + DI.Field23          
 END            
 ,'0043'                          --Product          
 ,'00467775'     --Policy          
 --,REPLACE(STR(DI.Field22,4),' ','0')        --Division   PK Modified 12/12/2014 QC#198130        
 ,'0001'                   --Division        
 ,'001'                          --PolicyEligibilityGroupClass          
 ,'01'                          --Choice          
 ,CASE                          --EffectiveDateofEmployeeCoverage          
 WHEN Field38 IS NULL THEN           
  CASE           
  WHEN DATEDIFF(DAY,'01/01/2015',SUBSTRING(DI.Field28, 1, 2) + '/' + SUBSTRING(DI.Field28, 3, 2) + '/' + SUBSTRING(DI.Field28, 5, 4)) > 0 THEN          
   SUBSTRING(DI.Field28, 1, 2) + '/' + SUBSTRING(DI.Field28, 3, 2) + '/' + SUBSTRING(DI.Field28, 5, 4)          
  ELSE          
   '01/01/2015'          
  END       
        
 WHEN CAST(SUBSTRING(Field38, 1, 2) + '/' + SUBSTRING(Field38, 3, 2) + '/' + SUBSTRING(Field38, 5, 4) AS DATE) < CAST('01/01/2015' AS DATE)      
 THEN '01/01/2015'           
 ELSE           
  SUBSTRING(DI.Field38, 1, 2) + '/' + SUBSTRING(DI.Field38, 3, 2) + '/' + SUBSTRING(DI.Field38, 5, 4)            
 END          
 ,'00000000'                         --Earnings          
 ,'WK'                          --EarningsPeriod          
 ,'000000'                         --EmployeePostTaxContribution          
FROM           
 DataInGeneric DI          
WHERE           
 DI.mapEmployersID = @intEmployersID          
AND DI.mapJobsID = @intJobsID          
AND DI.Field25='NJ' 
AND DI.mapFileLoadLogID = @TCSFile_LoadLogId

/*****************************************************************************                    
 TCS Mapping - LTD Coverage Record Mapping                   
******************************************************************************/  
          
INSERT INTO DataOutTCSCoverage          
(          
  mapEmployersID          
 ,mapJobsID          
 ,RecordType          
 ,CustomerNumber          
 ,EmployeeID          
 ,Product          
 ,Policy          
 ,Division          
 ,PolicyEligibilityGroupClass          
 ,Choice          
 ,EffectiveDateofEmployeeCoverage          
 ,Earnings          
 ,EarningsPeriod          
 ,EmployeePostTaxContribution            
)         
SELECT DISTINCT          
  @intEmployersID                      --mapEmployersID          
 ,@intJobsID                        --mapJobsID          
 ,'03'                         --RecordType          
 ,@varCustomerNumber                 --CustomerNumber          
 ,CASE          
  WHEN Field27 IS NULL THEN  DI.Field23          
  ELSE DI.Field27 + '-' + DI.Field23          
  END            
 ,'0015'                         --Product          
 ,'00530432'     
																																			
 --,REPLACE(STR(DI.Field22,4),' ','0')                  --Division   
 ,REPLACE(STR(isNull(Div.Division,999),4),' ','0')                 --Division, 
       
--------------------------------------------------------------------------------------------        
--Updated by SM 12/12/2014 QC#198130            
-- ,CASE                         --PolicyEligibilityGroupClass          
--  WHEN DI.Field39 = '1' THEN '001'          
--  WHEN DI.Field39 = '2' THEN '002'          
--  END           
 ,'001'                         --PolicyEligibilityGroupClass          
--------------------------------------------------------------------------------------------         
 ,'01'                         --Choice          
 ,SUBSTRING(DI.Field41, 1, 2) + '/' + SUBSTRING(DI.Field41, 3, 2) + '/' + SUBSTRING(DI.Field41, 5, 4) --EffectiveDateofEmployeeCoverage          
 ,REPLACE(REPLACE(STR((CONVERT(MONEY,DI.Field34,2)/1200),9,2),'.',''),' ','0')       --Earnings          
 ,'MO'                         --EarningsPeriod          
 ,'100000'                        --EmployeePostTaxContribution          
                                   
FROM           
 DataInGeneric DI   
 
 Left Join #TempDivisionREF Div On 
	Div.SSN = DI.Field4
	       
WHERE           
 DI.mapEmployersID = @intEmployersID          
AND           
 DI.mapJobsID = @intJobsID          
AND           
 DI.Field39 IN ('1','2')         
--------------------------------------------------------------------------------------------        
--Updated by SM 12/12/2014 QC#198130           
And          
    (   CONVERT(MONEY,DI.Field34,2)/100 < 115380          
  or DI.Field39 =  '1')          
--------------------------------------------------------------------------------------------          
AND DI.mapFileLoadLogID = @TCSFile_LoadLogId

INSERT INTO DataOutTCSCoverage          
(          
  mapEmployersID          
 ,mapJobsID          
 ,RecordType          
 ,CustomerNumber          
 ,EmployeeID          
 ,Product          
 ,Policy          
 ,Division          
 ,PolicyEligibilityGroupClass          
 ,Choice          
 ,EffectiveDateofEmployeeCoverage          
 ,Earnings          
 ,EarningsPeriod          
 ,EmployeePostTaxContribution            
)   
SELECT DISTINCT          
  @intEmployersID                      --mapEmployersID          
 ,@intJobsID                        --mapJobsID          
 ,'03'                         --RecordType          
 ,@varCustomerNumber                --CustomerNumber          
 ,CASE          
  WHEN Field27 IS NULL THEN  DI.Field23          
  ELSE DI.Field27 + '-' + DI.Field23          
  END            
 ,'0038'          
 ,'00580784'          
 --,REPLACE(STR(DI.Field22,4),' ','0')                  --Division   PK Modified 12/12/2014 QC#198130        
 ,'0001'                   --Division            
 ,'001'          
 ,'01'                         --Choice          
 ,SUBSTRING(DI.Field41, 1, 2) + '/' + SUBSTRING(DI.Field41, 3, 2) + '/' + SUBSTRING(DI.Field41, 5, 4) --EffectiveDateofEmployeeCoverage          
 ,REPLACE(REPLACE(STR((CONVERT(MONEY,DI.Field34,2)/1200),9,2),'.',''),' ','0')       --Earnings          
 ,'MO'                         --EarningsPeriod          
 ,'000000'                        --EmployeePostTaxContribution          
                                     
FROM           
 DataInGeneric DI    
	      
WHERE           
 DI.mapEmployersID = @intEmployersID          
AND           
 DI.mapJobsID = @intJobsID          
AND           
 DI.Field39 ='2'          
AND          
 CONVERT(MONEY,DI.Field34,2)/100 >= 115380  
 AND DI.mapFileLoadLogID = @TCSFile_LoadLogId

 EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     

 /*****************************************************************************                    
 Update Trailer Record Counts          
******************************************************************************/                
               
SET @varLogMsg = 'Update Trailer Record Counts'             
EXEC sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID           
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR     

Drop Table #TempDivisionREF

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
