create procedure stage.sp_DataIO_Move_bSwift_to_DataIO_ClientConfig
							(
								@intClientID		int,
								@intJobID 			int,
								@intSystemID		int,
								@intJobRunLogID		int,
								@intDirectionFlag	int
							)


AS


/******************************************************************
Purpose :	This Proc will populate the client configuration DataIO table(s).
			Table(s): DataIOClientDivision, DataIOClientLocation, DataIOClientDepartment, DataIOClientBenefitClass, DataIOClientBenefitPlan

Inputs  :   mapClientID
			mapJobID
			mapSystemID
			mapJobRunLogID
			mapDirectionFlag
		
Returns :   None

Authors	:	Bobby Viall			08/05/2010

History	:	Bobby Viall			04/06/2011
				verified all mapping is correct per new spec from business
			Bobby Viall			04/18/2011
				Added DataIOClientBusinessUnit, DataIOClientRegion
			Bobby Viall			01/18/2012
				verified all mapping is correct per the latest spec (updated 12/13/2011) as of 1/18/2012

Notes	:

*******************************************************************/

DECLARE	@intError			int
DECLARE	@varMessage			varchar(2000)
DECLARE	@varSPName			varchar(100)
DECLARE @varLogMsg			varchar(255)

SET		@varSPName = 'sp_DataIO_Move_bSwift_to_DataIO_ClientConfig'


SET		@varLogMsg = 'Move XML data into the DataIOClientDivision table '

INSERT INTO	DataIOClientDivision
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[TestFlag]
		,[DivisionID]
		,[DivisionName]
		,[DivisionShortName]
		,[DivisionCode]
		,[DivisionSubCode1]
		,[DivisionSubCode2]
		,[DivisionSubCode3]
		,[InactiveYN])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,NULL						-- [mapErrorCode]
		,Div.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]		
		,NULL						-- [TestFlag]
		
		,Div.[divisionID]			-- [DivisionID]
		,Div.[divisionName]			-- [DivisionName]
		,Div.[divisionShortName]	-- [DivisionShortName]
		,Div.[divisionCode]			-- [DivisionCode]
		,Div.[divisionSubCode1]		-- [DivisionSubCode1]
		,Div.[divisionSubCode2]		-- [DivisionSubCode2]
		,Div.[divisionSubCode3]		-- [DivisionSubCode3]
		,Div.[inactiveYN]			-- [InactiveYN]
FROM	bSwiftClientDivision Div
WHERE	Div.mapClientID				= @intClientID
	AND CAST(IsNull(Div.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
	BEGIN
		SET @intError = 1
		GOTO ERRORHANDLER
	END
	


SET		@varLogMsg = 'Move XML data into the DataIOClientLocation table '

INSERT INTO DataIOClientLocation
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[TestFlag]
		,[LocationID]
		,[LocationName]
		,[LocationShortName]
		,[LocationCode]
		,[LocationSubCode1]
		,[LocationSubCode2]
		,[LocationSubCode3]
		,[LocationSubCode4]
		,[LocationSubCode5]
		,[LocationSubCode6]
		,[InactiveYN])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,NULL						-- [mapErrorCode]
		,Loc.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]		
		,NULL						-- [TestFlag]
		
		,Loc.[locationID]			-- [LocationID]
		,Loc.[locationName]			-- [LocationName]
		,Loc.[locationShortName]	-- [LocationShortName]
		,Loc.[locationCode]			-- [LocationCode]
		,Loc.[locationSubCode1]		-- [LocationSubCode1]
		,Loc.[locationSubCode2]		-- [LocationSubCode2]
		,Loc.[locationSubCode3]		-- [LocationSubCode3]
		,Loc.[locationSubCode4]		-- [LocationSubCode4]
		,Loc.[locationSubCode5]		-- [LocationSubCode5]
		,Loc.[locationSubCode6]		-- [LocationSubCode6]
		,Loc.[inactiveYN]			-- [InactiveYN]
FROM	bSwiftClientLocation Loc
WHERE	Loc.mapClientID				= @intClientID
	AND CAST(IsNull(Loc.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
	BEGIN
		SET @intError = 2
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Move XML data into the DataIOClientDepartment table '

INSERT INTO	DataIOClientDepartment
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[TestFlag]
		,[DepartmentID]
		,[DepartmentName]
		,[DepartmentShortName]
		,[DepartmentCode]
		,[DepartmentSubCode1]
		,[DepartmentSubCode2]
		,[DepartmentSubCode3]
		,[InactiveYN])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,NULL						-- [mapErrorCode]
		,Dpt.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]		
		,NULL						-- [TestFlag]
		
		,Dpt.[departmentID]			-- [DepartmentID]
		,Dpt.[departmentName]		-- [DepartmentName]
		,Dpt.[departmentShortName]	-- [DepartmentShortName]
		,Dpt.[departmentCode]		-- [DepartmentCode]
		,Dpt.[departmentSubCode1]	-- [DepartmentSubCode1]
		,Dpt.[departmentSubCode2]	-- [DepartmentSubCode2]
		,Dpt.[departmentSubCode3]	-- [DepartmentSubCode3]
		,Dpt.[inactiveYN]			-- [InactiveYN]
FROM	bSwiftClientDept Dpt
WHERE	Dpt.mapClientID				= @intClientID
	AND CAST(IsNull(Dpt.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
	BEGIN
		SET @intError = 3
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Move XML data into the DataIOClientBenefitClass table '

INSERT INTO	DataIOClientBenefitClass
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[TestFlag]
		,[BenefitClassID]
		,[BenefitClassName]
		,[BenefitClassDescription]
		,[BenefitEligibleYN]
		,[ImportCode])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,NULL						-- [mapErrorCode]
		,Bcl.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]		
		,0							-- [TestFlag]
		
		,Bcl.[benefitClassID]		-- [BenefitClassID]
		,Bcl.[benefitClassName]		-- [BenefitClassName]
		,Bcl.[description]			-- [BenefitClassDescription]
		,Bcl.[benefitEligibleYN]	-- [BenefitEligibleYN]
		,Bcl.[importCode]			-- [ImportCode]
FROM	bSwiftClientBenClass Bcl
WHERE	Bcl.mapClientID				= @intClientID
	AND CAST(IsNull(Bcl.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
	BEGIN
		SET @intError = 4
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Move XML data into the DataIOClientBenefitPlan table '

INSERT INTO	DataIOClientBenefitPlan
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[TestFlag]
		,[PlanID]
		,[BenefitPlanTypeID]
		,[PlanName]
		,[PlanAbbreviation]
		,[InternalName]
		,[PlanNumber]
		,[COBRANumber]
		,[RxNumber]
		,[VendorID]
		,[Group]
		,[Group2]
		,[Group3]
		,[Group4]
		,[Group5]
		,[DeductionCode]
		,[DeductionCode2]
		,[DeductionCode3]
		,[Branch]
		,[Branch2]
		,[Branch3]
		,[Branch4]
		,[Branch5]
		,[OtherBenefit]
		,[EnrollmentTypeLV]
		,[CoordinateBenefitsYN]
		,[WaivePlan]
		,[ImportCode])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,NULL						-- [mapErrorCode]
		,Bpl.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]		
		,NULL						-- [TestFlag]
		
		,Bpl.[planID]				-- [PlanID]
		,Bpl.[benefitPlanTypeID]	-- [BenefitPlanTypeID]
		,Bpl.[planName]				-- [PlanName]
		,Bpl.[planAbbrev]			-- [PlanAbbreviation]
		,Bpl.[internalName]			-- [InternalName]
		,Bpl.[planNumber]			-- [PlanNumber]
		,Bpl.[cobraNumber]			-- [COBRANumber]
		,Bpl.[rxNumber]				-- [RxNumber]
		,Bpl.[vendorID]				-- [VendorID]
		,Bpl.[group]				-- [Group]
		,Bpl.[group2]				-- [Group2]
		,Bpl.[group3]				-- [Group3]
		,Bpl.[group4]				-- [Group4]
		,Bpl.[group5]				-- [Group5]
		,Bpl.[deductionCode]		-- [DeductionCode]
		,Bpl.[deductionCode2]		-- [DeductionCode2]
		,Bpl.[deductionCode3]		-- [DeductionCode3]
		,Bpl.[branch]				-- [Branch]
		,Bpl.[branch2]				-- [Branch2]
		,Bpl.[branch3]				-- [Branch3]
		,Bpl.[branch4]				-- [Branch4]
		,Bpl.[branch5]				-- [Branch5]
		,Bpl.[otherBenefit]			-- [OtherBenefit]
		,Bpl.[enrollmentTypeLV]		-- [EnrollmentTypeLV]
		,Bpl.[coordinateBenefitsYN]	-- [CoordinateBenefitsYN]
		,Bpl.[WaivePlan]			-- [WaivePlan]
		,Bpl.[importCode]			-- [ImportCode]
FROM	bSwiftBenPlan Bpl
WHERE	Bpl.mapClientID				= @intClientID
	AND CAST(IsNull(Bpl.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
	BEGIN
		SET @intError = 5
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Move XML data into the DataIOClientBusinessUnit table '

INSERT INTO	DataIOClientBusinessUnit
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[TestFlag]
		
		,[BusinessUnitID]
		,[BusinessUnitName]
		,[BusinessUnitShortName]
		,[BusinessUnitCode]
		,[BusinessUnitSubCode1]
		,[BusinessUnitSubCode2]
		,[BusinessUnitSubCode3]
		,[BusinessUnitSubCode4]
		,[BusinessUnitSubCode5]
		,[BusinessUnitSubCode6]
		,[InactiveYN])
SELECT	 @intJobID						-- [mapJobID]
		,@intJobRunLogID				-- [mapJobRunLogID]
		,@intDirectionFlag				-- [mapDirectionFlag]
		,@intSystemID					-- [mapSystemID]
		,@intClientID					-- [mapClientID]
		,NULL							-- [mapErrorCode]
		,cbu.[ClientID]					-- [ClientGroupID]
		,NULL							-- [ClientKey]		
		,0								-- [TestFlag]			-- updated per latest spec as of 1/18/2012
		
		,cbu.[BusinessUnitID]			-- [BusinessUnitID]
		,cbu.[BusinessUnitName]			-- [BusinessUnitName]
		,cbu.[BusinessUnitShortName]	-- [BusinessUnitShortName]
		,cbu.[BusinessUnitCode]			-- [BusinessUnitCode]
		,cbu.[BusinessUnitSubCode1]		-- [BusinessUnitSubCode1]
		,cbu.[BusinessUnitSubCode2]		-- [BusinessUnitSubCode2]
		,cbu.[BusinessUnitSubCode3]		-- [BusinessUnitSubCode3]
		,cbu.[BusinessUnitSubCode4]		-- [BusinessUnitSubCode4]
		,cbu.[BusinessUnitSubCode5]		-- [BusinessUnitSubCode5]
		,cbu.[BusinessUnitSubCode6]		-- [BusinessUnitSubCode6]
		,cbu.[InactiveYN]				-- [InactiveYN]
FROM	bSwiftClientBusinessUnit cbu
WHERE	cbu.mapClientID				= @intClientID
	AND CAST(IsNull(cbu.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
	BEGIN
		SET @intError = 6
		GOTO ERRORHANDLER
	END



SET		@varLogMsg = 'Move XML data into the DataIOClientRegion table '

INSERT INTO	DataIOClientRegion
		([mapJobID]
		,[mapJobRunLogID]
		,[mapDirectionFlag]
		,[mapSystemID]
		,[mapClientID]
		,[mapErrorCode]
		,[ClientGroupID]
		,[ClientKey]
		,[TestFlag]
		
		,[RegionID]
		,[RegionName]
		,[RegionShortName]
		,[RegionCode]
		,[RegionSubCode1]
		,[RegionSubCode2]
		,[RegionSubCode3]
		,[InactiveYN])
SELECT	 @intJobID					-- [mapJobID]
		,@intJobRunLogID			-- [mapJobRunLogID]
		,@intDirectionFlag			-- [mapDirectionFlag]
		,@intSystemID				-- [mapSystemID]
		,@intClientID				-- [mapClientID]
		,NULL						-- [mapErrorCode]
		,bcr.[ClientID]				-- [ClientGroupID]
		,NULL						-- [ClientKey]		
		,0							-- [TestFlag]			-- updated per latest spec as of 1/18/2012
		
		,bcr.[RegionID]				-- [RegionID]
		,bcr.[RegionName]			-- [RegionName]
		,bcr.[RegionShortName]		-- [RegionShortName]
		,bcr.[RegionCode]			-- [RegionCode]
		,bcr.[RegionSubCode1]		-- [RegionSubCode1]
		,bcr.[RegionSubCode2]		-- [RegionSubCode2]
		,bcr.[RegionSubCode3]		-- [RegionSubCode3]
		,bcr.[InactiveYN]			-- [InactiveYN]
FROM	bSwiftClientRegion bcr
WHERE	bcr.mapClientID				= @intClientID
	AND CAST(IsNull(bcr.removedDate,'12/31/9999') as datetime) >= CAST('12/31/9999' as datetime)

EXEC sp_dp_LogDataProcessorState @intJobID, @intJobRunLogID, 0, @varSPName, @varLogMsg, 1, -1, @@ERROR

IF @@ERROR != 0
	BEGIN
		SET @intError = 7
		GOTO ERRORHANDLER
	END
	
	
	

RETURN


ERRORHANDLER:
	--Get the SP Name
SELECT @varSPName = OBJECT_NAME(@@PROCID)



	-- Store the Error Message in the var
	SELECT @varMessage =
		CASE @intError
			WHEN 1 THEN 'Error - There was a problem inserting DataIOClientDivision records. '
			WHEN 2 THEN 'Error - There was a problem inserting DataIOClientLocation records. '
			WHEN 3 THEN 'Error - There was a problem inserting DataIOClientDepartment records. '
			WHEN 4 THEN 'Error - There was a problem inserting DataIOClientBenefitClass records. '
			WHEN 5 THEN 'Error - There was a problem inserting DataIOClientBenefitPlan records. '
			WHEN 6 THEN 'Error - There was a problem inserting DataIOClientBenefitClass records. '
			WHEN 7 THEN 'Error - There was a problem inserting DataIOClientRegion records. '			
		END

	--This will Raise the Error with the SP Name :: Error Message Set Above
	SET	@varMessage = @varSPName + ' :: ' + ISNULL(@varMessage,'')
	RAISERROR(@varMessage, 16, 1)

	RETURN

go
dba.stagetodbo
go
