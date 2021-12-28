SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

/****** Object:  Stored Procedure dbo.sp_dt_get_PersonCoverage_Into_Campus    Script Date: 4/5/2002 10:25:35 AM ******/
if exists (select * from sysobjects where id = object_id(N'[dbo].[sp_dt_get_PersonCoverage_Into_Campus]') and OBJECTPROPERTY(id, N'IsProcedure') = 1)
drop procedure [dbo].[sp_dt_get_PersonCoverage_Into_Campus]
GO




CREATE PROCEDURE [dbo].[sp_dt_get_PersonCoverage_Into_Campus]
	@mapJobsId 		int

/******************************************************************
Purpose :   This stored procedure will move the information from PersonCoverage to Campus
			It will:
				1) Retrieve data from the mapFieldRelations table to determine if a change to a
					particular field will cause an update and trigger an update

				2) Verify data from Campus against Mapper and will:
					- Insert new record, if the coverage id for a person does not matched, into a
					designated destination server
							
					- Update an existing record in the Mapper database
Inputs  :	@mapJobsId	Job ID   

Returns :   None

Authors :	Christopher Richards	Created
			Consutants				Created

			Hung Bui				Modified	07/19/2001
									1) Add @mapJobsId as input
									2) Add variables and codes for LinkedServer instead of hard coding
									3) Cleaning up								

			Hung Bui				Modified	07/24/2001
									Round certain fields to 2 decimals
*******************************************************************/

AS

SET NOCOUNT ON


-- Declare variables for PersonCoverageClone
DECLARE @intEmployersID 		int 
DECLARE @inteMapjobsID 			int
DECLARE @intPersonsCoverageID 	int 
DECLARE @intPersonsID 			int 
DECLARE @intProductsID 			int 
DECLARE @intOptionsID 			int 
DECLARE @tHasCOB 				tinyint 
DECLARE	@inteeCoverageLevelsID 	int 
DECLARE	@sCoverageBeginDate 	smalldatetime 
DECLARE	@sCoverageChangeDate 	smalldatetime 
DECLARE	@sCoverageEndDate 		smalldatetime 
DECLARE	@sCOBRABegin 			smalldatetime 
DECLARE	@sCOBRAEnd 				smalldatetime 
DECLARE	@sCOBRAPaidThru 		smalldatetime 
DECLARE	@inteeElectionTypeID 	int 
DECLARE	@inteeEventID 			int 
DECLARE	@sEventDate 			smalldatetime 
DECLARE	@vPCPName1 				varchar(100) 
DECLARE	@vPCPName2 				varchar(100) 
DECLARE	@fPayPeriodCost 		float 
DECLARE	@fMonthlyCost 			float 
DECLARE	@fMonthlyPremuim 		float 
DECLARE	@fVolume 				float 
DECLARE	@vEmployerKey 			varchar(30) 
DECLARE	@mupdateNum 			money 
DECLARE	@fRate 					float  
DECLARE	@rDataChangeDate 		RecordChangeDate 
DECLARE	@intAuditLogonID 		int 


-- Declare variables for PersonCoverageCampus
DECLARE @intEmployersID1 		int 
DECLARE @inteMapjobsID1 		int
DECLARE @intPersonsCoverageID1 	int 
DECLARE @intPersonsID1 			int 
DECLARE @intProductsID1 		int 
DECLARE @intOptionsID1 			int 
DECLARE @tHasCOB1 				tinyint 
DECLARE	@inteeCoverageLevelsID1 int 
DECLARE	@sCoverageBeginDate1 	smalldatetime 
DECLARE	@sCoverageChangeDate1 	smalldatetime 
DECLARE	@sCoverageEndDate1 		smalldatetime 
DECLARE	@sCOBRABegin1 			smalldatetime 
DECLARE	@sCOBRAEnd1 			smalldatetime 
DECLARE	@sCOBRAPaidThru1 		smalldatetime 
DECLARE	@inteeElectionTypeID1 	int 
DECLARE	@inteeEventID1 			int 
DECLARE	@sEventDate1 			smalldatetime 
DECLARE	@vPCPName11 			varchar(100) 
DECLARE	@vPCPName21 			varchar(100) 
DECLARE	@fPayPeriodCost1 		float 
DECLARE	@fMonthlyCost1 			float 
DECLARE	@fMonthlyPremuim1 		float 
DECLARE	@fVolume1 				float 
DECLARE	@vEmployerKey1 			varchar(30) 
DECLARE	@mupdateNum1 			money 
DECLARE	@fRate1 				float  
DECLARE	@rDataChangeDate1 		RecordChangeDate 
DECLARE	@intAuditLogonID1 		int 


-- Declare the boolean variables to check the update
DECLARE @bintEmployersID 		int 
DECLARE @binteMapjobsID 		int
DECLARE @bintPersonsCoverageID 	int 
DECLARE @bintPersonsID 			int 
DECLARE @bintProductsID 		int 
DECLARE @bintOptionsID 			int 
DECLARE @btHasCOB 				tinyint 
DECLARE	@binteeCoverageLevelsID int 
DECLARE	@bsCoverageBeginDate 	smalldatetime 
DECLARE	@bsCoverageChangeDate 	smalldatetime 
DECLARE	@bsCoverageEndDate 		smalldatetime 
DECLARE	@bsCOBRABegin 			smalldatetime 
DECLARE	@bsCOBRAEnd 			smalldatetime 
DECLARE	@bsCOBRAPaidThru 		smalldatetime 
DECLARE	@binteeElectionTypeID 	int 
DECLARE	@binteeEventID 			int 
DECLARE	@bsEventDate 			smalldatetime 
DECLARE	@bvPCPName1 			varchar(100) 
DECLARE	@bvPCPName2 			varchar(100) 
DECLARE	@bfPayPeriodCost 		float 
DECLARE	@bfMonthlyCost 			float 
DECLARE	@bfMonthlyPremuim 		float 
DECLARE	@bfVolume 				float 
DECLARE	@bvEmployerKey 			varchar(30) 
DECLARE	@bmupdateNum 			money 
DECLARE	@bfRate 				money 
DECLARE	@brDataChangeDate 		RecordChangeDate 
DECLARE	@bintAuditLogonID 		int 

-- Declare variables for trigupdateflg field
DECLARE @tintEmployersID 		int 
DECLARE @tinteMapjobsID 		int
DECLARE @tintPersonsCoverageID 	int 
DECLARE @tintPersonsID 			int 
DECLARE @tintProductsID 		int 
DECLARE @tintOptionsID 			int 
DECLARE @ttHasCOB 				tinyint 
DECLARE @tinteeCoverageLevelsID int 
DECLARE	@tsCoverageBeginDate 	int 
DECLARE	@tsCoverageChangeDate 	int 
DECLARE	@tsCoverageEndDate 		int 
DECLARE	@tsCOBRABegin 			int 
DECLARE	@tsCOBRAEnd 			int 
DECLARE	@tsCOBRAPaidThru 		int
DECLARE	@tinteeElectionTypeID 	int 
DECLARE	@tinteeEventID 			int 
DECLARE	@tsEventDate 			int
DECLARE	@tvPCPName1 			int
DECLARE	@tvPCPName2 			int
DECLARE	@tfPayPeriodCost 		int
DECLARE	@tfMonthlyCost 			int
DECLARE	@tfMonthlyPremuim 		int
DECLARE	@tfVolume 				int
DECLARE	@tvEmployerKey 			int
DECLARE	@tmupdateNum 			int
DECLARE	@tfRate 				int
DECLARE	@trDataChangeDate 		int
DECLARE	@tintAuditLogonID 		int 

DECLARE @trgupvalue 			int
DECLARE @fieldname 				varchar(50)
DECLARE @maxrec 				int
DECLARE @maxrec1 				int
DECLARE @maxrec_fin 			int
DECLARE @sqlin 					nvarchar(3000)   
DECLARE @sqlup 					nvarchar(3000)
DECLARE @interrno 				int  
DECLARE @testupdate 			int


-- Variables store LinkServer information
DECLARE @varServerName 			varchar(255)
DECLARE @varDatabaseName 		varchar(255)
DECLARE @varUserName 			varchar(255)
DECLARE @varPassword 			varchar(255)
DECLARE @intCurrentDatabase 	int
DECLARE @varProv				varchar(255)	/* Store LinkedServer Provider Name */
DECLARE @varProvider			varchar(255)	/* Store LinkedServer Provider string */

DECLARE @nvarSql			nvarchar(255)	/* Store SQL statement to be executed */

-- Initialize the boolean variables to 0
SET @bintEmployersID = 0
SET @binteMapjobsID = 0
SET @bintPersonsCoverageID = 0
SET @bintPersonsID = 0
SET @bintProductsID = 0
SET @bintOptionsID = 0
SET @btHasCOB = 0
SET @binteeCoverageLevelsID = 0
SET @bsCoverageBeginDate = 0
SET @bsCoverageChangeDate = 0
SET @bsCoverageEndDate = 0
SET @bsCOBRABegin = 0
SET @bsCOBRAEnd = 0
SET @bsCOBRAPaidThru = 0
SET @binteeElectionTypeID = 0
SET @binteeEventID = 0
SET @bsEventDate = 0
SET @bvPCPName1 = 0
SET @bvPCPName2 = 0
SET @bfPayPeriodCost = 0
SET @bfMonthlyCost = 0
SET @bfMonthlyPremuim = 0
SET @bfVolume = 0
SET @bvEmployerKey = 0
SET @bmupdateNum = 0
SET @bfRate = 0
SET @brDataChangeDate = 0
SET @bintAuditLogonID = 0


-- Declare a cursor to set the values of the boolean variables
-- Retrieve FieldNames for a Job that have UpdateFlag set to one
DECLARE set_perm_cur_ps CURSOR FOR 
	SELECT 	UPPER(LTRIM(RTRIM(fieldname))), triggerupdateflag  
	
	FROM 	dbo.mapFieldRelations 
	
	-- HTB Added "mapJobsID = @mapJobsId"
	WHERE 	mapJobsID = @mapJobsId
	AND 	sourcetablename = 'PERSONSCOVERAGE' 
	AND 	updateflag = 1

SET NOCOUNT ON

-- Looping through the cursor
--		Set update and trigger update values for particular fields
OPEN  set_perm_cur_ps

FETCH NEXT FROM set_perm_cur_ps into @fieldname, @trgupvalue

WHILE @@FETCH_STATUS = 0
	BEGIN

		IF @fieldname = 'EMAPEMPLOYERSID' 
			BEGIN
				SET @bintEmployersID = 1
				SET @tintEmployersID = @trgupvalue 
			END

		IF @fieldname = 'EMAPJOBSSID' 
			BEGIN
				SET @binteMapjobsID = 1
				SET @tinteMapjobsID = @trgupvalue 
			END

		IF @fieldname = 'PERSONSCOVERAGEID'
			BEGIN
				SET @bintPersonsCoverageID = 1 
				SET @tintPersonsCoverageID = @trgupvalue 
			END

		IF @fieldname = 'PERSONSID'
			BEGIN
				SET  @bintPersonsID = 1 
				SET  @tintPersonsID = @trgupvalue
			END 

		IF @fieldname = 'PRODUCTSID'
			BEGIN 
				SET @bintProductsID = 1 
				SET @tintProductsID = @trgupvalue
			END 

		IF @fieldname = 'OPTIONSID'
			BEGIN
				SET @bintOptionsID = 1
				SET @tintOptionsID = @trgupvalue 
			END

		IF @fieldname = 'HASCOB' 
			BEGIN
				SET @btHasCOB = 1 
				SET @ttHasCOB = @trgupvalue 
			END

		IF @fieldname = 'EECOVERAGELEVELSID'
			BEGIN
				SET @binteeCoverageLevelsID = 1 
				SET @tinteeCoverageLevelsID = @trgupvalue 
			END

		IF @fieldname = 'COVERAGEBEGINDATE'
			BEGIN
				SET @bsCoverageBeginDate = 1 
				SET @tsCoverageBeginDate = @trgupvalue 
			END

		IF @fieldname = 'COVERAGECHANGEDATE'
			BEGIN
				SET @bsCoverageChangeDate = 1 
				SET @tsCoverageChangeDate = @trgupvalue 
			END

		IF @fieldname = 'COVERAGEENDDATE'
			BEGIN 
				SET @bsCoverageEndDate = 1 
				SET @tsCoverageEndDate = @trgupvalue 
			END

		IF @fieldname = 'COBRABEGIN'
			BEGIN
				SET @bsCOBRABegin = 1 
				SET @tsCOBRABegin = @trgupvalue 
			END

		IF @fieldname = 'COBRAEND'
			BEGIN
				SET @bsCOBRAEnd = 1 
				SET @tsCOBRAEnd = @trgupvalue 
			END

		IF @fieldname = 'COBRAPAIDTHRU'
			BEGIN
				SET @bsCOBRAPaidThru = 1 
				SET @tsCOBRAPaidThru = @trgupvalue 
			END

		IF @fieldname = 'EEELECTIONTYPEID'
			BEGIN
				SET @binteeElectionTypeID = 1
				SET @tinteeElectionTypeID = @trgupvalue 
			END

		IF @fieldname = 'EEEVENTID'
			BEGIN
				SET @binteeEventID = 1 
				SET @tinteeEventID = @trgupvalue
			END 

		IF @fieldname = 'EVENTDATE'
			BEGIN
				SET @bsEventDate = 1 
				SET @tsEventDate = @trgupvalue 
			END

		IF @fieldname = 'PCPNAME1'
			BEGIN
				SET @bvPCPName1 = 1
				SET @tvPCPName1 = @trgupvalue 
			END

		IF @fieldname = 'PCPNAME2'
			BEGIN
				SET @bvPCPName2 = 1 
				SET @tvPCPName2 = @trgupvalue 
			END

		IF @fieldname = 'PAYPERIODCOST'
			BEGIN
				SET @bfPayPeriodCost = 1 
				SET @tfPayPeriodCost = @trgupvalue 
			END

		IF @fieldname = 'MONTHLYCOST'
			BEGIN
				SET @bfMonthlyCost = 1 
				SET @tfMonthlyCost = @trgupvalue 
			END

		IF @fieldname = 'MONTHLYPREMUIM'
			BEGIN
				SET @bfMonthlyPremuim = 1 
				SET @tfMonthlyPremuim = @trgupvalue 
			END

		IF @fieldname = 'VOLUME'
			BEGIN
				SET @bfVolume = 1 
				SET @tfVolume = @trgupvalue 
			END

		IF @fieldname = 'EMPLOYERKEY'
			BEGIN
				SET @bvEmployerKey = 1 
				SET @tvEmployerKey = @trgupvalue 
			END

		IF @fieldname = 'UPDATENUM'
			BEGIN
				SET @bmupdateNum = 1 
				SET @tmupdateNum = @trgupvalue 
			END

		IF @fieldname = 'RATE'
			BEGIN
				SET @bfRate = 1 
				SET @tfRate = @trgupvalue 
			END

		IF @fieldname = 'DATACHANGEDATE'
			BEGIN
				SET @brDataChangeDate = 1 
				SET @trDataChangeDate = @trgupvalue 
			END

		IF @fieldname = 'AUDITLOGONID'
			BEGIN
				SET @bintAuditLogonID = 1 
				SET @tintAuditLogonID = @trgupvalue 
			END

	  	FETCH NEXT FROM set_perm_cur_ps into @fieldname, @trgupvalue  
	  	
	END

CLOSE  set_perm_cur_ps
DEALLOCATE set_perm_cur_ps


-- Get the Linked Server Information from mapJobs and mapServerAddresses
SELECT @varServerName = Servername, 
		@varDatabaseName = DatabaseName, 
		@varUserName = UserName, 
		@varPassword = Password, 
		@intCurrentDatabase = CurrentDatabase

FROM 	mapJobs MJ INNER JOIN mapServerAddresses MSA
		ON MJ.DestServerAddressID = MSA.mapServerAddressesID
		
WHERE 	MJ.mapJobsID = @mapJobsID

-- If we are not inside the current database
IF @intCurrentDatabase = 0
	BEGIN
		/* Add the linked Server */
		/* We need to Drop the Linked Server, and then re-add it */
		EXEC sp_dropserver @varServerName

		SELECT @varProvider = 'MSDASQL'
		SELECT @varProv = 'DRIVER={SQL Server};SERVER= ' + @varServerName + ';UID= ' + @varUserName + ';PWD= ' + @varPassword + ';'	

		EXEC sp_addlinkedserver 
			@server = @varServerName, 
    			@srvproduct = N' ',
    			@provider = @varProvider,
    			@provstr = @varProv

		EXEC sp_addlinkedsrvlogin @varServerName, 'false', NULL, @varUserName, @varPassword    			
	END

PRINT '----- Add LinkedServer -----'

-- to get the personcoverageid from personcoverage
-- DECLARE get_max_ps CURSOR FOR 
--	SELECT max(PersonscoverageID) FROM [64.168.228.216].[eelife_v2].[dbo].[personcoverage]  

SET @nvarSql = 'DECLARE get_max_ps CURSOR FOR'  + char(10) + char(13)
SET @nvarSql = @nvarSql + 'SELECT max(PersonscoverageID) FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[personcoverage]'

PRINT @nvarSql

EXEC(@nvarSql)

OPEN  get_max_ps 

FETCH NEXT FROM get_max_ps into @maxrec

CLOSE  get_max_ps
DEALLOCATE get_max_ps

-- to get the personcoverageid from apppersoncoverage
-- DECLARE get_max_ps1 CURSOR FOR 
-- SELECT max(PersonscoverageID) FROM [64.168.228.216].[eelife_v2].[dbo].[apppersoncoverage]  

SET @nvarSql = 'DECLARE get_max_ps1 CURSOR FOR'  + char(10) + char(13)
SET @nvarSql = @nvarSql + 'SELECT max(PersonscoverageID) FROM [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[apppersoncoverage]'

PRINT @nvarSql

EXEC(@nvarSql)

OPEN  get_max_ps1 

FETCH NEXT FROM get_max_ps1 into @maxrec1

CLOSE  get_max_ps1
DEALLOCATE get_max_ps1

-- take the greater of the above values(maxrec)
SET @maxrec_fin = isnull(@maxrec, 0) 

IF isnull(@maxrec1, 0) > isnull(@maxrec, 0)
	SET @maxrec_fin = isnull(@maxrec1, 0)

PRINT  @maxrec_fin

-- Fetches the records from the table personcoverage
DECLARE verify_cursor_ps CURSOR FOR 
	SELECT 	* 
	
	FROM 	dbo.personcoveragecampus pcc RIGHT OUTER JOIN dbo.personcoveragehtb pc
			ON LTRIM(RTRIM(pcc.PersonscoverageID)) = 
				LTRIM(RTRIM(pc.PersonscoverageID))  
				
	WHERE 	pc.MapJobsID = @mapJobsId 
	
	ORDER BY 
			pc.PersonscoverageID

-- open the cursor and fetch the records into variable
SET NOCOUNT ON

OPEN verify_cursor_ps

-- Get First row
FETCH NEXT FROM verify_cursor_ps INTO  
	@intEmployersID, @inteMapjobsID, @intPersonsCoverageID, @intPersonsID, @intProductsID, 
    @intOptionsID, @tHasCOB, @inteeCoverageLevelsID, @sCoverageBeginDate, @sCoverageChangeDate, 
    @sCoverageEndDate, @sCOBRABegin, @sCOBRAEnd, @sCOBRAPaidThru, @inteeElectionTypeID, 
    @inteeEventID, @sEventDate, @vPCPName1, @vPCPName2, @fPayPeriodCost, @fMonthlyCost, 
    @fMonthlyPremuim, @fVolume, @vEmployerKey, @mupdateNum, @fRate, @rDataChangeDate, @intAuditLogonID, 
    
    @intEmployersID1, @inteMapjobsID1, @intPersonsCoverageID1, @intPersonsID1, 
    @intProductsID1, @intOptionsID1, @tHasCOB1,	@inteeCoverageLevelsID1, @sCoverageBeginDate1,	
	@sCoverageChangeDate1,	@sCoverageEndDate1, @sCOBRABegin1, @sCOBRAEnd1, @sCOBRAPaidThru1, 
	@inteeElectionTypeID1, @inteeEventID1, @sEventDate1, @vPCPName11, @vPCPName21, 
	@fPayPeriodCost1, @fMonthlyCost1, @fMonthlyPremuim1, @fVolume1, @vEmployerKey1,	@mupdateNum1, 
	@fRate1, @rDataChangeDate1, @intAuditLogonID1 
	
-- PRINT 'fetch'
WHILE @@FETCH_STATUS = 0

	BEGIN  
		-- Round fields to 2 decimals
		SET @fPayPeriodCost = ROUND(ISNULL(@fPayPeriodCost, 0), 2)
		SET @fMonthlyCost = ROUND(ISNULL(@fMonthlyCost, 0), 2)
		SET @fMonthlyPremuim = ROUND(ISNULL(@fMonthlyPremuim, 0), 2)
		
		SET @fPayPeriodCost1 = ROUND(ISNULL(@fPayPeriodCost1, 0), 2)
		SET @fMonthlyCost1 = ROUND(ISNULL(@fMonthlyCost1, 0), 2)
		SET @fMonthlyPremuim1 = ROUND(ISNULL(@fMonthlyPremuim1, 0), 2)

		-- [DEVELOPMENT].[eemapperv2].[dbo].[persons]
		-- [64.168.228.216].[eelife_v2].[dbo].[personcoverage]
		-- checking for PersonscoverageID
		IF ISNULL(@intPersonsCoverageID, 0) <> ISNULL(@intPersonsCoverageID1, 0)
			--PRINT 'insert'
			BEGIN --2
				SET @sqlin = ''  
				
				SET @maxrec_fin = @maxrec_fin + 1 

				--PRINT 'insert'
				-- SET @sqlin = 'INSERT into [64.168.228.216].[eelife_v2].[dbo].[personcoverage]   VALUES(' + CONVERT(varchar(30), @maxrec_fin) + ', ' + CONVERT(varchar(30), @intPersonsID1) 
				SET @sqlin = 'INSERT into [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[personcoverage]' + char(10) + char(13)
				SET @sqlin = @sqlin + 'VALUES(' + CONVERT(varchar(30), @maxrec_fin) + ', '
				SET @sqlin = @sqlin + CONVERT(varchar(30), @intPersonsID1) + ', '
				SET @sqlin = @sqlin + CONVERT(varchar(30), @intProductsID1) + ', '
				SET @sqlin = @sqlin + CONVERT(varchar(30), @intOptionsID1) + ', '
				SET @sqlin = @sqlin + CONVERT(varchar(30), @intEmployersID1) + ', '
				SET @sqlin = @sqlin + CONVERT(varchar(30), ISNULL(@tHasCOB1,0)) + ', '
				SET @sqlin = @sqlin + CONVERT(varchar(30), isnull(@inteeCoverageLevelsID1,0)) + ', '
				SET @sqlin = @sqlin + "'" + LTRIM(RTRIM(convert(varchar(30), @sCoverageBeginDate1))) + "'" + ', '
				SET @sqlin = @sqlin + "'" + LTRIM(RTRIM(convert(varchar(30), @sCoverageChangeDate1))) + "'" + ', '
				SET @sqlin = @sqlin + "'" + convert(varchar(30), LTRIM(RTRIM(ISNULL(@sCoverageEndDate1, '')))) + "'" + ', '
				SET @sqlin = @sqlin + "'" + convert(varchar(30), LTRIM(RTRIM(ISNULL(@sCOBRABegin1, '')))) + "'" + ', '
				SET @sqlin = @sqlin + "'" + convert(varchar(30), LTRIM(RTRIM(ISNULL(@sCOBRAEnd1, '')))) + "'" + ', '
				SET @sqlin = @sqlin + "'" + convert(varchar(30),LTRIM(RTRIM(ISNULL(@sCOBRAPaidThru1, '')))) + "'" + ', '
				SET @sqlin = @sqlin + CONVERT(varchar(30), @inteeElectionTypeID1) + ', '
				SET @sqlin = @sqlin + CONVERT(varchar(30), @inteeEventID1) + ', '
				SET @sqlin = @sqlin + "'" + convert(varchar(30),LTRIM(RTRIM(ISNULL(@sEventDate1, '')))) + "'" + ', '
				SET @sqlin = @sqlin + "'" + LTRIM(RTRIM(ISNULL(@vPCPName11, ''))) + "'" + ', '
				SET @sqlin = @sqlin + "'" + LTRIM(RTRIM(ISNULL(@vPCPName21, ''))) + "'" + ', '
				SET @sqlin = @sqlin + CONVERT(VARCHAR(30), ISNULL(@fPayPeriodCost1, 0)) + ', '
				SET @sqlin = @sqlin + CONVERT(VARCHAR(30), ISNULL(@fMonthlyCost1, 0)) + ', '
				SET @sqlin = @sqlin + CONVERT(VARCHAR(30), ISNULL(@fMonthlyPremuim1, 0)) + ', '
				SET @sqlin = @sqlin + CONVERT(VARCHAR(30), ISNULL(@fVolume1, 0)) + ', '
				SET @sqlin = @sqlin + "'" + LTRIM(RTRIM(ISNULL(@vEmployerKey1, ''))) + "'" + ', '
				SET @sqlin = @sqlin + CONVERT(VARCHAR(30), ISNULL(@mupdateNum1, 0)) + ', '
				SET @sqlin = @sqlin + CONVERT(VARCHAR(30), ISNULL(@fRate1,0)) + ', '
				SET @sqlin = @sqlin + 'NULL' + ', '
				SET @sqlin = @sqlin + CONVERT(VARCHAR(30), ISNULL(@intAuditLogonID1, 0)) + ')' 

				set nocount off

				PRINT @maxrec_fin
				PRINT @sqlin 

				exec sp_executesql @sqlin 

				set nocount on 

				IF @@ERROR <> 0 
					BEGIN
						CLOSE  verify_cursor_ps

						DEALLOCATE verify_cursor_ps

						SET @interrno  = 1

						GOTO ERRHANDLER
					END
			END
		ELSE
			BEGIN --3
				SET @testupdate = 0
				SET @sqlup = ''

				IF @intPersonsID <> @intPersonsID1 AND @bintPersonsID = 1
					BEGIN
						SET @sqlup = @sqlup + ' PersonsID = ' + CONVERT(varchar(30), @intPersonsID1) + ', ' 
						SET @testupdate = @testupdate + @tintPersonsID
					END

				IF @intProductsID <> @intProductsID1 AND @bintProductsID = 1
					BEGIN
						SET @sqlup = @sqlup + ' ProductsID = ' + CONVERT(varchar(30),  @intProductsID1) + ', '
						SET @testupdate = @testupdate + @tintProductsID
					END

				IF  @intOptionsID <>  @intOptionsID1 AND @bintOptionsID = 1
					BEGIN
						SET @sqlup = @sqlup + ' OptionsID  = ' + CONVERT(varchar(30),  @intOptionsID1) + ', '
						SET @testupdate = @testupdate + @tintOptionsID 
					END

				IF  @intEmployersID <>  @intEmployersID1  AND @bintEmployersID = 1
					BEGIN
						SET @sqlup = @sqlup + ' EmployersID  = ' + CONVERT(varchar(30),  @intEmployersID1) + ', '
						SET @testupdate = @testupdate + @tintEmployersID 
					END

				IF  ISNULL(@tHasCOB,0) <> ISNULL(@tHasCOB1,0) AND @btHasCOB = 1
					BEGIN	
						SET @sqlup = @sqlup + ' HasCOB = ' + CONVERT(varchar(30),ISNULL(@tHasCOB,0)) + ', '
						SET @testupdate = @testupdate + @ttHasCOB
					END

				IF  ISNULL(@inteeCoverageLevelsID,0) <> ISNULL(@inteeCoverageLevelsID1,0) AND @binteeCoverageLevelsID = 1
					BEGIN
						SET @sqlup = @sqlup + ' eeCoverageLevelsID = ' + CONVERT(varchar(30),ISNULL(@inteeCoverageLevelsID1,0))  + ', '
						SET @testupdate = @testupdate + @tinteeCoverageLevelsID
					END

				IF LTRIM(RTRIM(@sCoverageBeginDate)) <> LTRIM(RTRIM(@sCoverageBeginDate1)) AND @bsCoverageBeginDate = 1
					BEGIN
						SET @sqlup = @sqlup + ' CoverageBeginDate = ' + "'" + LTRIM(RTRIM(convert(varchar(30), @sCoverageBeginDate1))) + "'" + ', '
						SET @testupdate = @testupdate + @tsCoverageBeginDate
					END

				IF  LTRIM(RTRIM(@sCoverageChangeDate)) <>  LTRIM(RTRIM(@sCoverageChangeDate1)) AND @bsCoverageChangeDate = 1
					BEGIN
						SET @sqlup = @sqlup + ' CoverageChangeDate = ' + "'" + LTRIM(RTRIM(convert(varchar(30), @sCoverageChangeDate1))) + "'" + ', '
						SET @testupdate = @testupdate + @tsCoverageChangeDate
					END

				IF  LTRIM(RTRIM( ISNULL(@sCoverageEndDate,''))) <> LTRIM(RTRIM( ISNULL(@sCoverageEndDate1,''))) AND @bsCoverageEndDate = 1
					BEGIN
						SET @sqlup = @sqlup + ' CoverageEndDate = ' + "'" + convert(varchar(30), LTRIM(RTRIM( ISNULL(@sCoverageEndDate1,'')))) + "'" + ', '
						SET @testupdate = @testupdate +  @tsCoverageEndDate
					END

				IF LTRIM(RTRIM( ISNULL(@sCOBRABegin,''))) <> LTRIM(RTRIM( ISNULL(@sCOBRABegin1,''))) AND @bsCOBRABegin = 1
					BEGIN
						SET @sqlup = @sqlup + ' COBRABegin = ' +  "'" + convert(varchar(30), LTRIM(RTRIM( ISNULL(@sCOBRABegin1,'')))) + "'" + ', '
						SET @testupdate = @testupdate + @tsCOBRABegin
					END

				IF LTRIM(RTRIM( ISNULL(@sCOBRAEnd,''))) <> LTRIM(RTRIM( ISNULL(@sCOBRAEnd1,''))) AND @bsCOBRAEnd = 1
					BEGIN
						SET @sqlup = @sqlup + ' COBRAEnd = ' + "'" + convert(varchar(30),LTRIM(RTRIM( ISNULL(@sCOBRAEnd1,'')))) + "'" + ', '
						SET @testupdate = @testupdate + @tsCOBRAEnd
					END

				IF LTRIM(RTRIM( ISNULL(@sCOBRAPaidThru,''))) <> LTRIM(RTRIM( ISNULL(@sCOBRAPaidThru1,''))) AND @bsCOBRAPaidThru = 1
					BEGIN
						SET @sqlup = @sqlup + ' COBRAPaidThru = ' + "'" + convert(varchar(30),LTRIM(RTRIM( ISNULL(@sCOBRAPaidThru1,'')))) + "'" + ', '
						SET @testupdate = @testupdate + @tsCOBRAPaidThru
					END

				IF  @inteeElectionTypeID <>  @inteeElectionTypeID1 AND @binteeElectionTypeID = 1
					BEGIN
						SET @sqlup = @sqlup + ' eeElectionTypeID  = ' +  CONVERT(varchar(30), @inteeElectionTypeID1) + ', '
						SET @testupdate = @testupdate + @tinteeElectionTypeID
					END

				IF @inteeEventID <> @inteeEventID1 AND @binteeEventID = 1
					BEGIN
						SET @sqlup = @sqlup + ' eeEventID = ' +  CONVERT(varchar(30), @inteeEventID1) + ', '
						SET @testupdate = @testupdate + @tinteeEventID
					END

				IF LTRIM(RTRIM( ISNULL(@sEventDate,''))) <>  LTRIM(RTRIM( ISNULL(@sEventDate1,''))) AND @bsEventDate = 1
					BEGIN
						SET @sqlup = @sqlup + ' EventDate = ' +  "'" + convert(varchar(30),LTRIM(RTRIM( ISNULL(@sEventDate1,'')))) + "'" + ', '
						SET @testupdate = @testupdate + @tsEventDate 
					END

				IF LTRIM(RTRIM( ISNULL(@vPCPName1,''))) <> LTRIM(RTRIM( ISNULL(@vPCPName11,''))) AND @bvPCPName1 = 1
					BEGIN
						SET @sqlup = @sqlup + ' PCPName1 = ' + "'" + LTRIM(RTRIM( ISNULL(@vPCPName11,''))) + "'" + ', '
						SET @testupdate = @testupdate + @tvPCPName1
					END

				IF LTRIM(RTRIM( ISNULL(@vPCPName2,''))) <> LTRIM(RTRIM( ISNULL(@vPCPName21,''))) AND @bvPCPName2 = 1
					BEGIN
						SET @sqlup = @sqlup + ' PCPName2 = ' + "'" + LTRIM(RTRIM( ISNULL(@vPCPName21,''))) + "'" + ', '
						SET @testupdate = @testupdate + @tvPCPName2
					END

				IF ISNULL(@fPayPeriodCost,0) <>  ISNULL(@fPayPeriodCost1,0) AND @bfPayPeriodCost = 1
					BEGIN
						SET @sqlup = @sqlup + ' PayPeriodCost = ' +  CONVERT(varchar(30),ISNULL(@fPayPeriodCost1,0)) + ', '
						SET @testupdate = @testupdate + @tfPayPeriodCost
					END

				IF  ISNULL(@fMonthlyCost,0) <>   ISNULL(@fMonthlyCost1,0) AND @bfMonthlyCost = 1
					BEGIN
						SET @sqlup = @sqlup + ' MonthlyCost = ' +  CONVERT(varchar(30),ISNULL(@fMonthlyCost1,0)) + ', '
						SET @testupdate = @testupdate + @tfMonthlyCost
					END

				IF  ISNULL(@fMonthlyPremuim,0) <>   ISNULL(@fMonthlyPremuim1,0) AND @bfMonthlyPremuim = 1
					BEGIN
						SET @sqlup = @sqlup + ' MonthlyPremuim = ' +  CONVERT(varchar(30),ISNULL(@fMonthlyPremuim1,0)) + ', '
						SET @testupdate = @testupdate + @tfMonthlyPremuim
					END

				IF  ISNULL(@fVolume,0) <>  ISNULL(@fVolume1,0) AND @bfVolume = 1
					BEGIN
						SET @sqlup = @sqlup + ' Volume = ' +   CONVERT(varchar(30),ISNULL(@fVolume1,0))  + ', '
						SET @testupdate = @testupdate + @tfVolume
					END

				IF LTRIM(RTRIM( ISNULL(@vEmployerKey,''))) <> LTRIM(RTRIM( ISNULL(@vEmployerKey1,''))) AND @bvEmployerKey = 1
					BEGIN
						SET @sqlup = @sqlup + ' EmployerKey = ' +  "'" + LTRIM(RTRIM( ISNULL(@vEmployerKey1,''))) + "'" + ', '
						SET @testupdate = @testupdate + @tvEmployerKey
					END

				IF ISNULL(@mupdateNum,0) <> ISNULL(@mupdateNum1,0) AND @tmupdateNum = 1
					BEGIN
						SET @sqlup = @sqlup + ' updateNum = ' + CONVERT(varchar(30), ISNULL(@mupdateNum1,0)) + ', '
						SET @testupdate = @testupdate + @tmupdateNum
					END

				IF  ISNULL(@fRate,0) <>   ISNULL(@fRate1,0) AND @bfRate = 1
					BEGIN
						SET @sqlup = @sqlup + ' Rate = ' + CONVERT(varchar(30),  ISNULL(@fRate1,0)) + ', '
						SET @testupdate = @testupdate + @tfRate
					END

				IF  ISNULL(@intAuditLogonID,0) <>  ISNULL(@intAuditLogonID1,'') AND @bintAuditLogonID = 1
					BEGIN
						SET @sqlup = @sqlup + ' AuditLogonID = ' +   CONVERT(varchar(30),ISNULL(@intAuditLogonID1,0))  + ', '
						SET @testupdate = @testupdate + @tintAuditLogonID
					END

				SET @sqlup = LTRIM(RTRIM(@sqlup))

				-- Strip off the last comma
				IF SUBSTRING(@sqlup, LEN(@sqlup), 1) =  ','
					BEGIN
						SET @sqlup = SUBSTRING(@sqlup, 1, (LEN(@sqlup)) - 1)
					END

				IF @sqlup <> '' AND @testupdate <> 0
					BEGIN
						-- SET @sqlup = 'UPDATE [64.168.228.216].[eelife_v2].[dbo].[personcoverage]  SET '  + @sqlup  + ' WHERE  PersonsCoverageID = ' +   "'" + @intPersonsCoverageID1 + "'"
						SET @sqlup = 'UPDATE [' + @varServerName + '].[' + @varDatabaseName + '].[dbo].[personcoverage]' + char(10) + char(13) + 'SET ' + @sqlup
						SET @sqlup = @sqlup + 'WHERE PersonsCoverageID = ' + "'" + @intPersonsCoverageID1 + "'"

						exec sp_executesql @sqlup 
					END
     
				IF @@ERROR <> 0 
					BEGIN
						CLOSE verify_cursor_ps

						DEALLOCATE verify_cursor_ps

						SET @interrno = 2

						GOTO ERRHANDLER
					END
			END 

		-- Get next row
		FETCH NEXT FROM verify_cursor_ps INTO  
			@intEmployersID, @inteMapjobsID, @intPersonsCoverageID, @intPersonsID, @intProductsID, 
			@intOptionsID, @tHasCOB, @inteeCoverageLevelsID, @sCoverageBeginDate, @sCoverageChangeDate, 
			@sCoverageEndDate, @sCOBRABegin, @sCOBRAEnd, @sCOBRAPaidThru, @inteeElectionTypeID, 
			@inteeEventID, @sEventDate, @vPCPName1, @vPCPName2, @fPayPeriodCost, @fMonthlyCost, 
			@fMonthlyPremuim, @fVolume, @vEmployerKey, @mupdateNum, @fRate, @rDataChangeDate, 
			@intAuditLogonID, @intEmployersID1, @inteMapjobsID1, @intPersonsCoverageID1, @intPersonsID1, 
			@intProductsID1, @intOptionsID1, @tHasCOB1,	@inteeCoverageLevelsID1, @sCoverageBeginDate1,	
			@sCoverageChangeDate1,	@sCoverageEndDate1, @sCOBRABegin1, @sCOBRAEnd1, @sCOBRAPaidThru1, 
			@inteeElectionTypeID1, @inteeEventID1, @sEventDate1, @vPCPName11, @vPCPName21, 
			@fPayPeriodCost1, @fMonthlyCost1, @fMonthlyPremuim1, @fVolume1, @vEmployerKey1,	@mupdateNum1, 
			@fRate1, @rDataChangeDate1, @intAuditLogonID1 

	END --1

CLOSE  verify_cursor_ps
DEALLOCATE verify_cursor_ps
    
RETURN 

--end


ERRHANDLER:

	IF @interrno = 1
		BEGIN 
			RAISERROR('Records  could not be inserted into Personscoverage(CAMPUS) table.', 16, 1)

			RETURN 
		END
	ELSE
		BEGIN    
			RAISERROR('Personscoverage(CAMPUS) Records  could not be updated .',16,1)

			RETURN
		END 







GO

SET QUOTED_IDENTIFIER  OFF    SET ANSI_NULLS  ON 
GO

