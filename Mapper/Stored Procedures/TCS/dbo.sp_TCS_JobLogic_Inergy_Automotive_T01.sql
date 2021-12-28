create procedure stage.sp_TCS_JobLogic_Inergy_Automotive_T01          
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
Purpose :	This Proc will run job-specific logic for Inergy Automotive          
          
Inputs  :	EmployersID          
			JobID          
			LoadLogID          
			TestMode          
           
Returns :   None          
          
Authors :	Jeremy Gannaway		QC#95598		07/27/2010          
          
History:    Jeremy Gannaway		QC#119464		05/19/2011
			- Modified Coverage Record Mappings For LTD and STD
				- Division 
				- EffectiveDateOfEmployeeCoverage			
				- PolicyEligibilityGroupClass
			- Modified FMLA2 Mappings
				- ReportingGroup
	    Jay Buckley			QC#192817		05/22/2014
	    		- Modified Coverage Record mappings for STD
	    			- PolicyEligibilityGroupClass
	    Jay Buckley			QC#193876		07/01/2014
	    		- Modified Coverage Record mappings for LTD
	    			- added new division for split out of location UA
	    Jay Buckley			QC#195140		07/31/2014
	    		- updated PEG conversion for Division 7 this now matches Div 8 & 9
	   
	    Séamus Cunningham QC#202328 14/Apr/2015    
			- updates on the Conversion Mappings and PEG Mappings     
	
	    Rachel Farris QC#207580  08/01/2017
	    		-- update mappings for conversion and PEG
				
Notes:            
          
Sample:          
          
DECLARE @intEmployersID  int          
DECLARE @intJobsID   int          
DECLARE @intLogLoadID  int          
DECLARE @intTestMode  int          
          
SET  @intEmployersID  = 20002          
SET  @intJobsID    = 1401          
SET  @intLogLoadID   = -1          
SET  @intTestMode   = 1          
          
EXEC  [dbo].[sp_TCS_JobLogic_Inergy_Automotive_T01]   @intEmployersID,           
													  @intJobsID,          
													  @intLogLoadID,          
													  @intTestMode       
*******************************************************************/          
          
DECLARE @intError    int          
DECLARE @varMessage    varchar(255)          
DECLARE @varSPName    varchar(50)          
DECLARE @varStoredProc   varchar(200)          
DECLARE @varLogMsg    varchar(200)          

DECLARE @customerNumber varchar(25)          
DECLARE @customerName varchar(100)

DECLARE @intTotalIndividualBasicDataRecords int
DECLARE @intTotalCoverageRecords int
DECLARE @intTotalPaymentDeductionRecords int
DECLARE @intTotalFMLA1DataRecords int
DECLARE @intTotalFMLA2DataRecords int

SET NOCOUNT ON          
          
SET @varStoredProc = 'sp_TCS_JobLogic_Inergy_Automotive_T01'    
SET @customerNumber = '330949349'
/** QC#207580 SET @customerName = 'Inergy Automotive Systems (USA) LLC'  */
SET @CustomerName = 'Plastic Omnium- Inergy Automotive'  --QC#207580

/*****************************************************************************          
 TCS Mapping - STD Coverage Record Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - STD Coverage Record Mapping'   

INSERT INTO DataOutTCSCoverage
(
	mapEmployersID,
	mapJobsID,
	RecordType,
	CustomerNumber,
	EmployeeID,
	Product,
	Policy,
	Division,
	PolicyEligibilityGroupClass,
	Choice,
	EffectiveDateofEmployeeCoverage,
	CoverageTerminationDate,
	Earnings,
	EarningsPeriod,
	EmployeePostTaxContribution		
)
SELECT DISTINCT
	@intEmployersID,										--mapEmployersID
	@intJobsID,												--mapJobsID
	'03',													--RecordType
	@customerNumber,										--CustomerNumber
	DI.Field1,												--EmployeeID
	'0469',													--Product
	'00127925',												--Policy
	CASE													--Division
		WHEN DI.Field20 + DI.Field24 = 'ADAN5' THEN '0005'
		WHEN DI.Field20 + DI.Field24 = 'ANAUE' THEN '0006'
		WHEN DI.Field20 = 'TR'	     		   THEN '0007'
		WHEN DI.Field20 + DI.Field24 = 'ADAN3' THEN '0008'													
		WHEN DI.Field20 + DI.Field24 = 'ANAN3' THEN '0009'
		WHEN DI.Field20 + DI.Field24 = 'UA9Z3' THEN '0010'
		WHEN DI.Field20 + DI.Field24 = 'UAAN3' THEN '0011'
		-- QC#202328 -----------    
		WHEN DI.Field20 + DI.Field24 = 'FXV3R' THEN '0014'     
		WHEN DI.Field20 + DI.Field24 = 'FXAN3' THEN '0015'     
		------------------------     
		-- QC#207580 -----------
		WHEN DI.Field20 + DI.Field24 = 'SYV3R' THEN '0016'
		WHEN DI.Field20 + DI.Field24 = 'SYAN3' THEN '0017'
	    ELSE NULL		
	END,
	NULL,													--PolicyEligibilityGroupClass
	'01',													--Choice
	CASE													--EffectiveDateofEmployeeCoverage
		WHEN DI.Field20 IN ('AD','AN','TR') THEN
			CASE
				WHEN DateDiff(d, Convert(DateTime,'02/01/2008'), Convert(DateTime,DI.Field15)) > 0 
				THEN CONVERT(varchar,CONVERT(datetime, DI.Field15), 101)
				ELSE '02/01/2008'
			END
		WHEN DI.Field20 IN ('UA') THEN
			CASE
				WHEN DateDiff(d, Convert(DateTime,'06/01/2011'), Convert(DateTime,DI.Field15)) > 0 
				THEN CONVERT(varchar,CONVERT(datetime, DI.Field15), 101)
				ELSE '06/01/2011'
			END
	      -- QC#202328 -----------    
		  WHEN DI.Field20 IN ('FX') THEN      
		   CASE      
			WHEN DateDiff(d, Convert(DateTime,'04/01/2015'), Convert(DateTime,DI.Field15)) > 0       
			THEN CONVERT(varchar,CONVERT(datetime, DI.Field15), 101)      
			ELSE '04/01/2015'      
		   END    
		   ------------------------  
	      -- QC#207580 -------------
		   WHEN DI.Field20 IN ('SY') Then
		   			
		   CASE      
		   	WHEN DateDiff(d, Convert(DateTime,'08/01/2017'), Convert(DateTime,DI.Field15)) > 0       
		   	THEN CONVERT(varchar,CONVERT(datetime, DI.Field15), 101)      
		   	ELSE '08/01/2017'      
		   END 
	END,
	NULL,													--CoverageTerminationDate
	'00000000',												--Earnings
	'WK ',													--EarningsPeriod
	'000000'												--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 		      

/*****************************************************************************          
 TCS Mapping - LTD Coverage Record Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - LTD Coverage Record Mapping'   

INSERT INTO DataOutTCSCoverage
(
	mapEmployersID,
	mapJobsID,
	RecordType,
	CustomerNumber,
	EmployeeID,
	Product,
	Policy,
	Division,
	PolicyEligibilityGroupClass,
	Choice,
	EffectiveDateofEmployeeCoverage,
	CoverageTerminationDate,
	Earnings,
	EarningsPeriod,
	EmployeePostTaxContribution		
)
SELECT DISTINCT
	@intEmployersID,										--mapEmployersID
	@intJobsID,												--mapJobsID
	'03',													--RecordType
	@customerNumber,										--CustomerNumber
	DI.Field1,												--EmployeeID
	'0038',													--Product
	'00029009',												--Policy
	CASE													--Division
		WHEN DI.Field20 = 'AD' THEN '0005'
		WHEN DI.Field20 = 'AN' THEN '0006'
		WHEN DI.Field20 = 'TR' THEN '0007'
	---	WHEN DI.Field20 = 'UA' THEN '0008'		~~~~~ JB07/01/2014
		WHEN DI.Field20 + DI.Field24 = 'UA9Z3' THEN '0008'
		WHEN DI.Field20 + DI.Field24 = 'UAAN3' THEN '0013'
	---							~~~~~ JB07/01/2014
		-- QC#202328 -----------    
		WHEN DI.Field20 = 'FX' THEN '0014'     
		------------------------   
		-- QC#207580 ------------
		WHEN DI.Field20 = 'SY' Then '0016'
		-------------------------
		ELSE NULL		
	END,
	NULL,													--PolicyEligibilityGroupClass
	'01',													--Choice
	CASE													--EffectiveDateofEmployeeCoverage
		WHEN DI.Field20 IN ('AD','AN','TR') THEN
			CASE
				WHEN DateDiff(d, Convert(DateTime,'09/01/2000'), Convert(DateTime,DI.Field15)) > 0 
				THEN CONVERT(varchar,CONVERT(datetime, DI.Field15), 101)
				ELSE '09/01/2000'
			END
		WHEN DI.Field20 IN ('UA') THEN
			CASE
				WHEN DateDiff(d, Convert(DateTime,'06/01/2011'), Convert(DateTime,DI.Field15)) > 0 
				THEN CONVERT(varchar,CONVERT(datetime, DI.Field15), 101)
				ELSE '06/01/2011'
			END
			  -- QC#202328 -----------    
			WHEN DI.Field20 IN ('FX') THEN      
			CASE      
			WHEN DateDiff(d, Convert(DateTime,'04/01/2015'), Convert(DateTime,DI.Field15)) > 0       
			THEN CONVERT(varchar,CONVERT(datetime, DI.Field15), 101)      
			ELSE '04/01/2015'      
			END    
			------------------------  
			-- QC#207580 -------------
			WHEN DI.Field20 IN ('SY') Then
			
			CASE      
				WHEN DateDiff(d, Convert(DateTime,'08/01/2017'), Convert(DateTime,DI.Field15)) > 0       
				THEN CONVERT(varchar,CONVERT(datetime, DI.Field15), 101)      
				ELSE '08/01/2017'      
			END 
			
	END,
	NULL,													--CoverageTerminationDate
	REPLACE(STR(REPLACE(CONVERT(DECIMAL(10,2),ROUND(CONVERT(DECIMAL(10,2), DI.Field21),2,1)),'.',''),8), ' ', '0'),			--Earnings
	'MO ',													--EarningsPeriod
	'000000'												--EmployeePostTaxContribution
FROM DataInGeneric DI
WHERE DI.mapEmployersID = @intEmployersID
	AND DI.mapJobsID = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 		

/*****************************************************************************          
 TCS Mapping - Peg Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - Peg Mapping'   

UPDATE DOCov
SET PolicyEligibilityGroupClass =
	CASE
	/* Old code Jay Buckley 5/22/2014
		WHEN Product = '0469' 
			AND Division IN ('0005','0006','0007','0008','0009','0010','0011')			
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 1*365.25						--less than 1 year
			THEN '001'
		WHEN Product = '0469' 
			AND Division IN ('0005','0006','0007','0008','0009','0010','0011')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 5*365.25						--1 to 5 years
			THEN '002'
		WHEN Product = '0469' 
			AND Division IN ('0005','0006','0007','0008','0009','0010','0011')			
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 10*365.25  					--5 to 10 years
			THEN '003'			
		WHEN Product = '0469' 
			AND Division IN ('0005','0006','0007','0008','0009','0010','0011')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 15*365.25					--10 to 15 years
			THEN '004'
		WHEN Product = '0469' 
			AND Division IN ('0005','0006','0007','0008','0009','0010','0011')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 20*365.25					--15 to 20 years
			THEN '005'			
		WHEN Product = '0469'
			AND Division IN ('0005','0006','0007','0008','0009','0010','0011')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) >= 20*365.25					--20 or more years		
			THEN '006'
		WHEN Product = '0038'
			AND Division IN ('0005','0006','0007','0008')
			AND Convert(decimal(10,2), DI.Field21) * 12.00 >= 60000.00							
			THEN '001'
		WHEN Product = '0038'
			AND Division IN ('0005','0006','0007','0008')
			AND Convert(decimal(10,2), DI.Field21) * 12.00 < 60000.00
			THEN '002'
		
		ELSE NULL	End of old Code		*/
		
		/* New Code 5/22/2014 */
		/* STD Divisions 5,6 & 7 */ /* Division 7 moved with 8 & 9 on 7/31/2014 */
		WHEN Product = '0469' 
			AND Division IN ('0005','0006')			
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 1*365.25						--less than 1 year
			THEN '001'
		WHEN Product = '0469' 
			AND Division IN ('0005','0006')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 5*365.25						--1 to 5 years
			THEN '002'
		WHEN Product = '0469' 
			AND Division IN ('0005','0006')			
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 10*365.25  					--5 to 10 years
			THEN '003'			
		WHEN Product = '0469' 
			AND Division IN ('0005','0006')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 15*365.25					--10 to 15 years
			THEN '004'
		WHEN Product = '0469' 
			AND Division IN ('0005','0006')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 20*365.25					--15 to 20 years
			THEN '005'			
		WHEN Product = '0469'
			AND Division IN ('0005','0006')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) >= 20*365.25					--20 or more years		
			THEN '006'
		WHEN Product = '0038'
			AND Division IN ('0005','0006')
			AND Convert(decimal(10,2), DI.Field21) * 12.00 >= 60000.00							
			THEN '001'
		/* Divisions 8 & 9 */
		WHEN Product = '0469' 
			AND Division IN ('0007','0008','0009')			
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 1*365.25					--less than 1 year
			THEN '007'
		WHEN Product = '0469' 
			AND Division IN ('0007','0008','0009')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 5*365.25					--1 to 5 years
			THEN '008'
		WHEN Product = '0469' 
			AND Division IN ('0007','0008','0009')			
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 10*365.25  					--5 to 10 years
			THEN '009'			
		WHEN Product = '0469' 
			AND Division IN ('0007','0008','0009')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 15*365.25					--10 to 15 years
			THEN '010'
		WHEN Product = '0469' 
			AND Division IN ('0007','0008','0009')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 20*365.25					--15 to 20 years
			THEN '011'			
		WHEN Product = '0469'
			AND Division IN ('0007','0008','0009')
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) >= 20*365.25					--20 or more years		
			THEN '012'
		/* Division 10 */
		WHEN Product = '0469' 
			AND Division = '0010'
			THEN '013'
		/* Division 11 */
		WHEN Product = '0469' 
			AND Division = '0011'			
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 1*365.25						--less than 1 year
			THEN '014'
		WHEN Product = '0469' 
			AND Division = '0011'
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 5*365.25						--1 to 5 years
			THEN '015'
		WHEN Product = '0469' 
			AND Division = '0011'		
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 10*365.25  					--5 to 10 years
			THEN '016'			
		WHEN Product = '0469' 
			AND Division = '0011'
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 15*365.25					--10 to 15 years
			THEN '017'
		WHEN Product = '0469' 
			AND Division = '0011'
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 20*365.25					--15 to 20 years
			THEN '018'			
		WHEN Product = '0469'
			AND Division = '0011'
			AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) >= 20*365.25					--20 or more years		
			THEN '019'
			     
  -- QC#202328 ---------------     
  /* Division 14 */    
    WHEN Product = '0469'       
   AND Division = '0014'         
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 1*365.25      --less than 1 year      
   THEN '001'      
  WHEN Product = '0469'       
   AND Division = '0014'      
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 5*365.25      --1 to 5 years      
   THEN '002'      
  WHEN Product = '0469'       
   AND Division = '0014'        
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 10*365.25       --5 to 10 years      
   THEN '003'         
  WHEN Product = '0469'       
   AND Division = '0014'      
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 15*365.25     --10 to 15 years      
   THEN '004'      
  WHEN Product = '0469'       
   AND Division = '0014'      
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 20*365.25     --15 to 20 years    
   THEN '005'         
  WHEN Product = '0469'      
   AND Division = '0014'      
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) >= 20*365.25     --20 or more years        
   THEN '006'     
       
  /* Division 15 */    
    WHEN Product = '0469'       
   AND Division = '0015'         
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 1*365.25      --less than 1 year      
   THEN '007'      
  WHEN Product = '0469'       
   AND Division = '0015'      
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 5*365.25      --1 to 5 years      
   THEN '008'      
  WHEN Product = '0469'       
   AND Division = '0015'        
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 10*365.25       --5 to 10 years      
   THEN '009'         
  WHEN Product = '0469'       
   AND Division = '0015'      
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 15*365.25     --10 to 15 years      
   THEN '010'      
  WHEN Product = '0469'       
   AND Division = '0015'      
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 20*365.25     --15 to 20 years      
   THEN '011'         
  WHEN Product = '0469'      
   AND Division = '0015'      
   AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) >= 20*365.25     --20 or more years        
   THEN '012'     
  ----------------------------     
  -----QC#207580 Add Division 0016
  /* Division 16 */    
      WHEN Product = '0469'       
     AND Division = '0016'         
     AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 1*365.25      --less than 1 year      
     THEN '001'      
    WHEN Product = '0469'       
     AND Division = '0016'      
     AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 5*365.25      --1 to 5 years      
     THEN '002'      
    WHEN Product = '0469'       
     AND Division = '0016'        
     AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 10*365.25       --5 to 10 years      
     THEN '003'         
    WHEN Product = '0469'       
     AND Division = '0016'      
     AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 15*365.25     --10 to 15 years      
     THEN '004'      
    WHEN Product = '0469'       
     AND Division = '0016'      
     AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 20*365.25     --15 to 20 years      
     THEN '005'         
    WHEN Product = '0469'      
     AND Division = '0016'      
     AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) >= 20*365.25     --20 or more years        
   THEN '006'     
  /* Division 17 */    
        WHEN Product = '0469'       
       AND Division = '0017'
       AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 1*365.25      --less than 1 year      
       THEN '007'      
      WHEN Product = '0469'       
       AND Division = '0017' 
       AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 5*365.25      --1 to 5 years      
       THEN '008'      
      WHEN Product = '0469'       
       AND Division = '0017'        
        AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 10*365.25       --5 to 10 years      
       THEN '009'         
      WHEN Product = '0469'       
       AND Division = '0017'      
       AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 15*365.25     --10 to 15 years      
       THEN '010'      
      WHEN Product = '0469'       
       AND Division = '0017'      
       AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) < 20*365.25     --15 to 20 years      
       THEN '011'         
      WHEN Product = '0469'      
       AND Division = '0017'      
        AND DateDiff(d, Convert(DateTime,DI.Field15), GetDate()) >= 20*365.25     --20 or more years        
 	THEN '012'     
   
  /* LTD */     
  -- QC#202328 ---------------     
  WHEN Product = '0038'      
   AND Division IN ('0005','0006','0007','0008','0013','0014', '0016') --QC#207580, added div 0016      
   AND Convert(decimal(10,2), DI.Field21) * 12.00 >= 60000.00             
   THEN '001'      
  WHEN Product = '0038'      
   AND Division IN ('0005','0006','0007','0008','0013','0014', '0016') --QC#207580, added div 0016      
   AND Convert(decimal(10,2), DI.Field21) * 12.00 < 60000.00      
   THEN '002'      
  ---------------------------- 
		
		ELSE NULL			
	END
FROM DataOutTCSCoverage DOCov 
	INNER JOIN DataInGeneric DI	
		ON DI.Field1 = DOCov.EmployeeID 
		AND DI.mapJobsID = DOCov.mapJobsID		
WHERE DOCov.mapEmployersID = @intEmployersID
	AND DOCov.mapJobsID = @intJobsID
	
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

/*****************************************************************************          
 TCS Mapping - FMLA2 Record Mapping         
******************************************************************************/           
SET @varLogMsg = 'TCS Mapping - FMLA2 Record Mapping'   

UPDATE DOFMLA2
SET ReportingGroup = 
	CASE													
		WHEN DI.Field20 + DI.Field24 = 'ADAN5' THEN '000005'
		WHEN DI.Field20 + DI.Field24 = 'ANAUE' THEN '000006'
		WHEN DI.Field20 = 'TR'				   THEN '000007'
		WHEN DI.Field20 + DI.Field24 = 'ADAN3' THEN '000008'													
		WHEN DI.Field20 + DI.Field24 = 'ANAN3' THEN '000009'
		WHEN DI.Field20 + DI.Field24 = 'UA9Z3' THEN '000010'
		WHEN DI.Field20 + DI.Field24 = 'UAAN3' THEN '000011'	
		-- QC#202328 ---------------  
		WHEN DI.Field20 + DI.Field24 = 'FXV3R' THEN '000014'   
		WHEN DI.Field20 + DI.Field24 = 'FXAN3' THEN '000015'
		----------------------------
		-- QC#207580 ---------------
		WHEN DI.Field20 + DI.Field24 = 'SYV3R' THEN '000016'
		WHEN DI.Field20 + DI.FIELD24 = 'SYAN3' THEN '000017'
		----------------------------
		ELSE NULL
	END	
FROM DataOutTCSFMLA2 DOFMLA2
	INNER JOIN DataInGeneric DI
	ON DI.Field1 = DOFMLA2.EmployeeID
	AND DI.mapJobsID = DOFMLA2.mapJobsID
WHERE DOFMLA2.mapEmployersID = @intEmployersID
	AND DOFMLA2.mapJobsID = @intJobsID

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 	

/*****************************************************************************          
 Remove NULL records        
******************************************************************************/           
SET @varLogMsg = 'Remove NULL Records'   

DELETE FROM DataOutTCSDemo
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSCoverage
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSDeduction
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA1
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )
	
DELETE FROM DataOutTCSFMLA2
WHERE (CustomerNumber IS NULL) 	
	AND( mapJobsID = @intJobsID )

EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR

/*****************************************************************************          
 Update Trailer Record Counts
******************************************************************************/      
     
SET @varLogMsg = 'Update Trailer Record Counts'   
EXEC sp_TCS_Update_TrailerCounts @intEmployersID, @intJobsID, @intLogLoadID 
EXEC sp_dp_LogDataProcessorState @intJobsID, @intLogLoadID, 0, @varStoredProc, @varLogMsg, 1, -1, @@ERROR 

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
