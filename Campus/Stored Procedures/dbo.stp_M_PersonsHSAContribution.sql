/******************************************************************************************
PROCEDURE NAME:	stp_M_PersonsHSAContribution
AUTHOR:		Carlis Knight
DATE CREATED:	3/5/2009
MODIFICATION HISTORY:
DATE		MODIFIED BY	MODIFICATION
----------  	-----------   	------------------------------------------------------------
********************************************************************************************/
CREATE PROCEDURE STAGE.stp_M_PersonsHSAContribution
	@PersonsID	int,
	@ProductsID	int,
	@CalendarYear	int,
	@EmployersID	int,
	@EmployerContribution	decimal(9,2),
	@PersonContribution		decimal(9,2),
	@MaxContributionMonth1	decimal(9,2),
	@MaxContributionMonth2	decimal(9,2),
	@MaxContributionMonth3	decimal(9,2),
	@MaxContributionMonth4	decimal(9,2),
	@MaxContributionMonth5	decimal(9,2),
	@MaxContributionMonth6	decimal(9,2),
	@MaxContributionMonth7	decimal(9,2),
	@MaxContributionMonth8	decimal(9,2),
	@MaxContributionMonth9	decimal(9,2),
	@MaxContributionMonth10	decimal(9,2),
	@MaxContributionMonth11	decimal(9,2),
	@MaxContributionMonth12	decimal(9,2),
	@AppPersonRecordID int,
	@DataChangeDate	smalldatetime,
	@AuditLogonID	int

AS

SET NOCOUNT ON

If Exists (SELECT * FROM AppPersonsHSAContribution WHERE PersonsID = @PersonsID AND ProductsID = @ProductsID AND CalendarYear = @CalendarYear AND AppPersonRecordID = @AppPersonRecordID)
	UPDATE	AppPersonsHSAContribution
	SET		EmployerContribution	=	@EmployerContribution,
			PersonContribution		=	@PersonContribution,
			MaxContributionMonth1	=	@MaxContributionMonth1,
			MaxContributionMonth2	=	@MaxContributionMonth2,
			MaxContributionMonth3	=	@MaxContributionMonth3,
			MaxContributionMonth4	=	@MaxContributionMonth4,
			MaxContributionMonth5	=	@MaxContributionMonth5,
			MaxContributionMonth6	=	@MaxContributionMonth6,
			MaxContributionMonth7	=	@MaxContributionMonth7,
			MaxContributionMonth8	=	@MaxContributionMonth8,
			MaxContributionMonth9	=	@MaxContributionMonth9,
			MaxContributionMonth10	=	@MaxContributionMonth10,
			MaxContributionMonth11	=	@MaxContributionMonth11,
			MaxContributionMonth12	=	@MaxContributionMonth12,
			AppPersonRecordID		=	@AppPersonRecordID,
			DataChangeDate			=	@DataChangeDate,
			AuditLogonID			=	@AuditLogonID
	WHERE	PersonsID				=	@PersonsID
			AND ProductsID			=	@ProductsID
			AND CalendarYear		=	@CalendarYear
			AND AppPersonRecordID	=	@AppPersonRecordID
Else
	INSERT INTO AppPersonsHSAContribution (PersonsID,ProductsID,CalendarYear,EmployersID,EmployerContribution,PersonContribution,MaxContributionMonth1,
		MaxContributionMonth2,MaxContributionMonth3,MaxContributionMonth4,MaxContributionMonth5,MaxContributionMonth6,MaxContributionMonth7,
		MaxContributionMonth8,MaxContributionMonth9,MaxContributionMonth10,MaxContributionMonth11,MaxContributionMonth12,AppPersonRecordID,
		DataChangeDate,AuditLogonID)
	VALUES (@PersonsID,@ProductsID,@CalendarYear,@EmployersID,@EmployerContribution,@PersonContribution,@MaxContributionMonth1,
		@MaxContributionMonth2,@MaxContributionMonth3,@MaxContributionMonth4,@MaxContributionMonth5,@MaxContributionMonth6,@MaxContributionMonth7,
		@MaxContributionMonth8,@MaxContributionMonth9,@MaxContributionMonth10,@MaxContributionMonth11,@MaxContributionMonth12,@AppPersonRecordID,
		@DataChangeDate,@AuditLogonID)


