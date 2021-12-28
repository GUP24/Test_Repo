SET QUOTED_IDENTIFIER  OFF
SET ANSI_NULLS  ON
GO

Create Procedure stage.PERA_ClassChangeScript_WeeklyRun
as

/***
	Date			: 2/21/2005
	Author			: yogesh
	Description		: This script changes the class for PERA members as per client requirements.
						It runs for "Plan 1" product.
	Run Schedule	: Weekly basis (preferably after the H01 load)


Modification History
Date			Name				Change	
3/30/2005		yogesh				Replace StatusID= 11 with StatusID = 4 as PERA has changed configuration.	
10/04/2006		richard collins		Removed Transaction from proc. - Release 7.33730 / TD #6373
1/5/2009		Carlis				Added handling for RI - Opt Out - TD #6022
***/

SET NOCOUNT ON

-- Start Variable Declaration
Declare @ProductsID int
Declare @OptionsID int
Declare @ErrorMessage varchar(200)
Declare @TaskID int
Declare @EmployersID int
Declare @AuditLogonID int
Declare @ClassDate smalldatetime
DECLARE @RIOptOutOption int, @RI1Option int, @RI2Option int, @RI3Option int, @RI4Option int
-- End Variable Declaration

-- Start Variable Initialization
Set @TaskID  = 28
Set @AuditLogonID = -6
Set @ClassDate = convert(varchar(10),getdate(),101)
-- End Variable Initialization
BEGIN

	SELECT	@ProductsID = IDValue
	FROM	CampusTaskIDValue
	WHERE	TaskID = @TaskID
			AND IDFieldName = 'ProductsID'

	SELECT	@EmployersID = IDValue
	FROM	CampusTaskIDValue
	WHERE	TaskID = @TaskID
			AND IDFieldName = 'EmployersID'
		
	SELECT	@RIOptOutOption = IDValue
	FROM	CampusTaskIDValue
	WHERE	TaskID = @TaskID
			AND IDFieldName = 'RIOptOutOption'
	
	SELECT	@RI1Option = IDValue
	FROM	CampusTaskIDValue
	WHERE	TaskID = @TaskID
			AND IDFieldName = 'RI1Option'

	SELECT	@RI2Option = IDValue
	FROM	CampusTaskIDValue
	WHERE	TaskID = @TaskID
			AND IDFieldName = 'RI2Option'

	SELECT	@RI3Option = IDValue
	FROM	CampusTaskIDValue
	WHERE	TaskID = @TaskID
			AND IDFieldName = 'RI3Option'

	SELECT	@RI4Option = IDValue
	FROM	CampusTaskIDValue
	WHERE	TaskID = @TaskID
			AND IDFieldName = 'RI4Option'

	--- Active and Any and eeClass NOT IN Active
	Update p
		set 	eeClassID = 1,
				ClassDate = @ClassDate,
				AuditLogonID = @AuditLogonID
	from Persons p 
	INNER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID and p.EmployersID = pc.EmployersID
	Where 	p.eePersonStatusID in (14) and 
					p.eeClassID  != 1 and 
					p.EmployersID = @EmployersID and
					EXISTS (Select * from PersonCoverage Where PersonsID = p.PersonsID and ProductsID = @ProductsID)

	if @@error <> 0
		begin
			Set @OptionsID = 0
			GOTO ErrorHandler
		end

	--- Retiree/Active and OptOut and eeClass NOT IN RI- Opt Out
	Update p
		set 	eeClassID = 2,
				ClassDate = @ClassDate,
				AuditLogonID = @AuditLogonID
	from Persons p 
	INNER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID and p.EmployersID = pc.EmployersID
	Where	pc.OptionsID = @RIOptOutOption  and 
					p.eePersonStatusID in (3,4) and 
					p.eeClassID  != 2

	if @@error <> 0
		begin
			Set @OptionsID = @RIOptOutOption
			GOTO ErrorHandler
		end

	--- Retiree/Active and Plan 1/1 Unit and eeClass NOT IN RI- 1
	Update p
		set 	eeClassID = 5,
				ClassDate = @ClassDate,
				AuditLogonID = @AuditLogonID
	from Persons p 
	INNER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID and p.EmployersID = pc.EmployersID
	Where	pc.OptionsID = @RI1Option and 
					p.eePersonStatusID in (3,4) and 
					p.eeClassID  != 5

	if @@error <> 0
		begin
			Set @OptionsID = @RI1Option
			GOTO ErrorHandler
		end

	--- Retiree/Active and Plan 1/2 Unit and eeClass NOT IN RI- 2
	Update p
		set 	eeClassID = 6,
				ClassDate = @ClassDate,
				AuditLogonID = @AuditLogonID
	from Persons p 
	INNER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID and p.EmployersID = pc.EmployersID
	Where	pc.OptionsID = @RI2Option  and 
					p.eePersonStatusID in (3,4) and 
					p.eeClassID  != 6

	if @@error <> 0
		begin
			Set @OptionsID =  @RI2Option 
			GOTO ErrorHandler
		end

	--- Retiree/Active and Plan 1/3 Unit and eeClass NOT IN RI- 3
	Update p
		set 	eeClassID = 9,
				ClassDate = @ClassDate,
				AuditLogonID = @AuditLogonID
	from Persons p 
	INNER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID and p.EmployersID = pc.EmployersID
	Where 	pc.OptionsID = @RI3Option  and 
					p.eePersonStatusID in (3,4) and 
					p.eeClassID  != 9

	if @@error <> 0
		begin
			Set @OptionsID = @RI3Option
			GOTO ErrorHandler
		end

	--- Retiree/Active and Plan 1/4 Unit and eeClass NOT IN RI- 4
	Update p
		set 	eeClassID = 10,
				ClassDate = @ClassDate,
				AuditLogonID = @AuditLogonID
	from Persons p 
	INNER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID and p.EmployersID = pc.EmployersID
	Where 	pc.OptionsID = @RI4Option   and 
					p.eePersonStatusID in (3,4) and 
					p.eeClassID  != 10

	if @@error <> 0
		begin
			Set @OptionsID = @RI4Option 
			GOTO ErrorHandler
		end

	--- Retiree/Active and No Coverage and eeClass NOT IN RI - Opt Out
	UPDATE	p
	SET 	eeClassID = 2,
			ClassDate = @ClassDate,
			AuditLogonID = @AuditLogonID
	FROM	Persons p 
			LEFT OUTER JOIN PersonCoverage pc ON p.PersonsID = pc.PersonsID
	WHERE 	p.EmployersID = @EmployersID
			AND pc.OptionsID IS NULL
			AND p.eePersonStatusID in (3,4)  
			AND p.eeClassID  != 2

	if @@error <> 0
		begin
			Set @OptionsID = -1 
			GOTO ErrorHandler
		end

	GOTO EndResult

ErrorHandler:
	Set @ErrorMessage = ' Error in processing records for OptionsID = '+ltrim(@OptionsID)+'. Please check PERA class change processing script'
	exec stp_I_CampusErrorLog @TaskID,@EmployersID,@ProductsID,0,@ErrorMessage,@AuditLogonID
EndResult:
END