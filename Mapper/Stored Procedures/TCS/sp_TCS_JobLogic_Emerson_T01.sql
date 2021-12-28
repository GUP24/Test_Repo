Create PROCEDURE stage.sp_TCS_JobLogic_Emerson_T01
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
Purpose : Perform custom job logic for the Emerson T01                  
                    
Inputs  :                     
                  
Returns :   None                    
                    
Authors : Jay Buckley 07/05/2016   QC# 206028
                    
History:	2/22/17 added coverage record creation for InSinkErator      
            03/08/2018 RFarris TASK0228800-default policy number for InSinkErator to 00225669 for STD Coverage       
            10/08/2018 Gopala - TASK0286973 - Modified Division Mapping
            02/13/2018 Gopala - TASK0319030 - PEG and Policy Mapping changes
	    05/16/2019 Gopala - TASK0338313 - Added STD and LTD Coverage records for Hermetic
	    05/21/2019 Gopala - TASK0338313 - Updated Vilter Coverage logic
		03/17/2020 Gopala - TASK0423422 - Removed EmersonTCS file and associated logic
                   
Notes:                    
                  
*******************************************************************/                    
                  
/*                  
 DECLARE @intClientID  int                  
 DECLARE @intJobID   int                  
 DECLARE @intSystemID  int                  
 DECLARE @intJobRunLogID  int                  
 DECLARE @intTestMode  int                  
 DECLARE @intAuditMode  int                  
 DECLARE @intTrackChanges int                  
                  
 SET  @intClientID  = 22034                
 SET  @intJobID    = 4609                
 SET  @intSystemID  = 1                  
 SET  @intJobRunLogID  = -1                  
 SET  @intTestMode   = 1                  
 SET  @intAuditMode  = 0                  
 SET  @intTrackChanges = 0                  
                   
 EXEC sp_TCS_JobLogic_Emerson_T01 @intClientID,                  
         @intJobID,                  
         @intSystemID,                  
         @intJobRunLogID,                  
         @intTestMode,                  
         @intAuditMode,                  
         @intTrackChanges                  
*/                  
                  
                   
DECLARE @intError   int                    
DECLARE @varMessage   varchar(2000)                    
DECLARE @varSPName   varchar(100)                    
DECLARE @varLogMsg   varchar(255)                  
DECLARE @vcRegValue   varchar(255)                  
                  
SET  @varSPName = 'sp_TCS_JobLogic_Emerson_T01'
/******************************************************************
Create STD Coverage record when STD Eff Date (Field24) is NOT NULL	- Vilter
*******************************************************************/
	
Set @varLogMsg = 'Create Coverage - STD - Vilter'
Insert Into DataIOTCSCoverage (
	mapDataChangeDate,
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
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
	EmployeePostTaxContribution)
Select Distinct
	GetDate (),
	@intJobID,
	@intJobRunLogID,
	0,
	@intSystemID,
	@intClientID,
	'03',
	'330949697',
	Gene.Field1,					-- EmployeeID
--	'0031',						-- Product
	CASE
		When Gene.Field37 = 'Non-Union' THEN '0469' 
		When Gene.Field37 in ('Executive','Exempt','Non-Exempt') THEN '0469' 
		ELSE '0031'								-- Product
	END,
--	'00225668',									-- Policy
	CASE
		When Gene.Field37 = 'Non-Union' THEN '00225669' 
		When Gene.Field37 in ('Executive','Exempt','Non-Exempt') THEN '00225669' 
		ELSE '00225668'		-- Policy
	END,
	'0057',						-- Division
	CASE						-- PolicyEligibilityGroupClass
/* TASK0319030
		WHEN Gene.Field37 = 'Executive' Then '023'
		WHEN Gene.Field37 = 'Exempt' Then '024'
		WHEN Gene.Field37 = 'Non-Exempt' Then '024'
		WHEN Gene.Field37 = 'Union' Then '025'
*/
		WHEN Gene.Field37 = 'Executive' Then '116'
		WHEN Gene.Field37 = 'Exempt' Then '116'
		WHEN Gene.Field37 = 'Non-Exempt' Then '116'
		WHEN Gene.Field37 = 'Non-Union' Then '116'
		WHEN Gene.Field37 = 'Union' Then '025'
	END,
	'01',						-- Choice
	--- Michelle requested this be removed
	---Case
	---	When Right(Field24, 4) < '2016' Then Convert(VarChar,Cast('8/1/2016' As DateTime),101)
	---	When Right(Field24, 4) = '2016' AND left(Field24, 2) in ('1/', '2/', '3/', '4/', '5/', '6/', '7/')
	---		Then Convert(VarChar,Cast('8/1/2016' As DateTime),101)
	---	Else Convert(VarChar,Cast(Field24 As DateTime),101)
	---End,
	Convert(VarChar,Cast(Field24 As DateTime),101),
	CASE
		When Gene.Field25 is Null Then ' '
			Else Convert(VarChar,Cast(Gene.Field25 As DateTime),101)
	END,
	REPLACE(STR(REPLACE(CAST(Gene.Field23 AS MONEY),'.',''),8),' ' ,'0'),
	'WK ',					-- EarningsPeriod,
--	'015000'				-- EmployeePostTaxContribution
	CASE
		When Gene.Field37 = 'Non-Union' THEN '000000' 
		When Gene.Field37 in ('Executive','Exempt','Non-Exempt') THEN '000000'		
		ELSE '015000'		-- EmployeePostTaxContribution
	END
From DataIOGeneric Gene
WHERE Gene.mapJobID = @intJobID
	AND Gene.Field24 is not NULL
		
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END 
 
 /******************************************************************
 Create LTD Coverage record when LTD Eff Date (Field26) is NOT NULL	-Vilter
 *******************************************************************/
 	
 Set @varLogMsg = 'Create Coverage - LTD - Vilter'
 
 Insert Into DataIOTCSCoverage (
 	mapDataChangeDate,
 	mapJobID,
 	mapJobRunLogID,
 	mapDirectionFlag,
 	mapSystemID,
 	mapClientID,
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
 	EmployeePostTaxContribution)
 Select Distinct
 	GetDate (),
 	@intJobID,
 	@intJobRunLogID,
 	0,
 	@intSystemID,
 	@intClientID,
 	'03',
 	'330949697',
 	Gene.Field1,				-- EmployeeID
 	'0038',					-- Product,
 	'00225666',				-- Policy,
 	'0057',					-- Division,
	CASE					-- PolicyEligibilityGroupClass
/* TASK0319030
		WHEN Gene.Field37 = 'Executive' Then '114'
		WHEN Gene.Field37 = 'Exempt' Then '114'
		WHEN Gene.Field37 = 'Non-Exempt' Then '114'
		WHEN Gene.Field37 = 'Union' Then '115'
*/
		WHEN Gene.Field37 = 'Executive' Then '136'
		WHEN Gene.Field37 = 'Exempt' Then '136'
		WHEN Gene.Field37 = 'Non-Exempt' Then '136'
		WHEN Gene.Field37 = 'Non-Union' Then '136'
		WHEN Gene.Field37 = 'Union' Then '115'
	END,
 	'01',					-- Choice,
 	---Case
	---	When Right(Field26, 4) < '2016' Then Convert(VarChar,Cast('8/1/2016' As DateTime),101)
	---	When Right(Field26, 4) = '2016' AND left(Field24, 2) in ('1/', '2/', '3/', '4/', '5/', '6/', '7/')
	---		Then Convert(VarChar,Cast('8/1/2016' As DateTime),101)
	---	Else Convert(VarChar,Cast(Field26 As DateTime),101)
	---End,
	Convert(VarChar,Cast(Gene.Field26 As DateTime),101),
 	CASE
 		When Gene.Field27 is Null Then ' '
 			Else Convert(VarChar,Cast(Gene.Field27 As DateTime),101)
 	END,
    	REPLACE(STR(REPLACE(CAST(Gene.Field23 AS MONEY)*52/12,'.',''),8),' ' ,'0'),
 	'MO ',					-- EarningsPeriod,
 --	'100000'				-- EmployeePostTaxContribution
 	CASE
		When Gene.Field37 = 'Non-Union' THEN '000000' 
		When Gene.Field37 in ('Executive','Exempt','Non-Exempt') THEN '000000'		
		ELSE '015000'		-- EmployeePostTaxContribution
	END
From DataIOGeneric Gene
 WHERE Gene.mapJobID = @intJobID
 	AND Gene.Field26 is not NULL
 		
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 IF @@ERROR != 0                       
  BEGIN                      
   SET @intError = 1                      
   GOTO ERRORHANDLER                      
  END                                                       
/******************************************************************
Create STD Coverage record when STD Eff Date (Field24) is NOT NULL	- InSinkErator
*******************************************************************/
	
Set @varLogMsg = 'Create Coverage - STD - InSinkErator'
Insert Into DataIOTCSCoverage (
	mapDataChangeDate,
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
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
	EmployeePostTaxContribution)
Select Distinct
	GetDate (),
	@intJobID,
	@intJobRunLogID,
	0,
	@intSystemID,
	@intClientID,
	'03',
	'330949697',
	Gen3.Field1,											-- EmployeeID
	'0469',												-- Product
	'00226420',										-- Policy(commented rfarris 03/08/2018)
	--TASK0319030 '00225669',                                         --Policy (added rfarris 03/08/2018)
	CASE												--Division
		When Gen3.Field26 = '103' THEN '0034'
		When Gen3.Field26 = '104' THEN '0134'
		WHEN Gen3.Field26 = '105' THEN '0234'
		ELSE '0999'
	END,
	Gen3.Field26,											-- PolicyEligibilityGroupClass
	'01',												-- Choice
	Convert(VarChar,Cast(Gen3.Field24 As DateTime),101),						--Coverage Effective
	CASE												--Coverage Term 
		When Gen3.Field25 is Null Then ' '
			Else Convert(VarChar,Cast(Gen3.Field25 As DateTime),101)
	END,
	REPLACE(STR(REPLACE(CAST(Field35 AS MONEY),'.','')* CAST(Field19 AS INT),8),' ' ,'0'),		--Earnings
	'WK ',												-- EarningsPeriod,
	'000000'											-- EmployeePostTaxContribution
From DataIOGeneric_3 Gen3
WHERE Gen3.mapJobID = @intJobID
	AND Gen3.Field24 is not NULL
		
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END 
 
 /******************************************************************
 Create LTD Coverage record when LTD Eff Date (Field27) is NOT NULL	- InSinkErator
 *******************************************************************/
 	
 Set @varLogMsg = 'Create Coverage - LTD - InSinkErator'
 
 Insert Into DataIOTCSCoverage (
 	mapDataChangeDate,
 	mapJobID,
 	mapJobRunLogID,
 	mapDirectionFlag,
 	mapSystemID,
 	mapClientID,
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
 	EmployeePostTaxContribution)
 Select Distinct
 	GetDate (),
 	@intJobID,
 	@intJobRunLogID,
 	0,
 	@intSystemID,
 	@intClientID,
 	'03',
 	'330949697',
 	Gen3.Field1,												-- EmployeeID
 	'0038',													-- Product,
 	'00225666',												-- Policy,
 	'0034',													-- Division,
	RIGHT('000' + Gen3.Field29,3),												-- PolicyEligibilityGroupClass
	'01',													-- Choice
 	Convert(VarChar,Cast(Gen3.Field27 As DateTime),101),							-- Coverage Effective
 	CASE													-- Coverage Term
 		When Gen3.Field28 is Null Then ' '
 			Else Convert(VarChar,Cast(Gen3.Field28 As DateTime),101)
 	END,
    	REPLACE(STR(REPLACE(CAST(Field35 AS MONEY),'.','')* CAST(Field19 AS INT) * 52 / 12,8),' ' ,'0'),	--Earnings
 	'MO ',													-- EarningsPeriod,
 	CASE													-- EmployeePostTaxContribution
 		When RIGHT('000' + Gen3.Field29,3) IN ('100', '101')
 			THEN '100000'
 			ELSE '000000'
 		END
 From DataIOGeneric_3 Gen3
 WHERE Gen3.mapJobID = @intJobID
 	AND Gen3.Field27 is not NULL
 		
 Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
 Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
 
 IF @@ERROR != 0                       
  BEGIN                      
   SET @intError = 1                      
   GOTO ERRORHANDLER                      
  END                                                       


/******************************************************************
Create STD Coverage record - Hermetic
*******************************************************************/
	
Set @varLogMsg = 'Create Coverage - STD - Hermetic'
Insert Into DataIOTCSCoverage (
	mapDataChangeDate,
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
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
	EmployeePostTaxContribution)
Select Distinct
	GetDate (),
	@intJobID,
	@intJobRunLogID,
	0,
	@intSystemID,
	@intClientID,
	'03',
	'330949697',
	Gen3.Field1,											-- EmployeeID
	'0469',												-- Product
	Gen3.Field25,											-- Policy
	Gen3.Field26,											--Division
	SUBSTRING(Gen3.Field27,2,3),									-- PolicyEligibilityGroupClass
	Gen3.Field28,											-- Choice
	Convert(VarChar,Cast(Gen3.Field29 As DateTime),101),						--Coverage Effective
	Convert(VarChar,Cast(Gen3.Field30 As DateTime),101),						--Coverage Term 
	REPLACE(STR(REPLACE(CAST(Field31 AS MONEY),'.',''),8),' ' ,'0'),				--Earnings
	Gen3.Field32,											-- EarningsPeriod,
	Gen3.Field33											-- EmployeePostTaxContribution
From DataIOGeneric_1 Gen3
WHERE Gen3.mapJobID = @intJobID
	AND Gen3.Field24 = '0469'
		
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END 

/******************************************************************
Create LTD Coverage record - Hermetic
*******************************************************************/
	
Set @varLogMsg = 'Create Coverage - LTD - Hermetic'
Insert Into DataIOTCSCoverage (
	mapDataChangeDate,
	mapJobID,
	mapJobRunLogID,
	mapDirectionFlag,
	mapSystemID,
	mapClientID,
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
	EmployeePostTaxContribution)
Select Distinct
	GetDate (),
	@intJobID,
	@intJobRunLogID,
	0,
	@intSystemID,
	@intClientID,
	'03',
	'330949697',
	Gen3.Field1,											-- EmployeeID
	'0038',												-- Product
	Gen3.Field35,											-- Policy
	Gen3.Field36,											-- Division
	Gen3.Field37,											-- PolicyEligibilityGroupClass
	Gen3.Field38,											-- Choice
	Convert(VarChar,Cast(Gen3.Field39 As DateTime),101),						-- Coverage Effective
	Convert(VarChar,Cast(Gen3.Field40 As DateTime),101),						-- Coverage Term 
	REPLACE(STR(REPLACE(CAST(Field41 AS MONEY),'.',''),8),' ' ,'0'),				-- Earnings
	Gen3.Field42,											-- EarningsPeriod,
	Gen3.Field43											-- EmployeePostTaxContribution
From DataIOGeneric_1 Gen3
WHERE Gen3.mapJobID = @intJobID
	AND Gen3.Field34 = '0038'
		
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)
Exec sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg 
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END 


/******************************************************************                                                                      
  Update Coverage record to error out blank records
*******************************************************************/  
SET @varLogMsg = 'Update Coverage Records'  
UPDATE Coverage
		Set mapErrorCode = 99
	FROM DataIOTCSCoverage Coverage
	WHERE Coverage.mapJobID = @intJobID
		AND Coverage.mapDirectionFlag = 0
		AND Coverage.CustomerNumber is NULL
                                                                      
Set @varLogMsg = @varLogMsg + ' - ' + Cast (@@RowCount As VarChar)                                        
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
IF @@ERROR != 0                 
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                                                    
         
/******************************************************************                                                                      
  Update Trailer Counts                                                                      
*******************************************************************/  
SET @varLogMsg = 'Update Trailer Counts'  
UPDATE Trailer
		Set mapErrorCode = 99
	FROM DataIOTCSTrailer Trailer
	WHERE Trailer.mapJobID = @intJobID
		AND Trailer.mapDirectionFlag = 0
--		AND Trailer.CustomerNumber is NULL
                                                                      
	Insert Into DataIOTCSTrailer (
		mapDataChangeDate,
		mapJobID,
		mapJobRunLogID,
		mapDirectionFlag,
		mapSystemID,
		mapClientID,
		RecordType,
		CustomerNumber		)
	Values (
		GetDate (),
		@intJobID,
		@intJobRunLogID,
		0,
			@intSystemID,
		@intClientID,
		'99',
		'330949697')

EXEC sp_TCS_DataIO_Update_TrailerCounts @intClientID, @intJobID, @intJobRunLogID                                              
                                               
EXEC sp_dp_LogDataProcessorState   @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg            
            
IF @@ERROR != 0                       
 BEGIN                      
  SET @intError = 1                      
  GOTO ERRORHANDLER                      
 END                                                    
RETURN      
/******************************************************************                                                                      
  Error Handler                                                                      
*******************************************************************/                               
ERRORHANDLER:                    
  --Get the SP Name from the SysObjects Table                  
 SELECT @varSPName = Name                  
 FROM SysObjects                  
 WHERE ID = @@PROCID                  
           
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
