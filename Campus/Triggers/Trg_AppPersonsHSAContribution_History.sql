/****** Object:  Trigger [dbo].[Trg_AppPersonsHSAContribution_History]    Script Date: 03/11/2009 15:47:52 ******/
SET ANSI_NULLS ON
GO
SET QUOTED_IDENTIFIER ON
GO
CREATE Trigger [dbo].[Trg_AppPersonsHSAContribution_History] on [dbo].[AppPersonsHSAContribution] for Insert,Update 

as 

IF NOT EXISTS (SELECT UserID FROM eeTriggerBypassUser WHERE UserID = system_user)
BEGIN

	declare @UpdateNumber money   

	select  @UpdateNumber  = max(dual) + 0.0001 from dual  

	insert into AppPersonsHSAContributionHistory 
		select *,@UpdateNumber, GetDate() 
		from inserted 

	update dual set dual = @UpdateNumber   

	UPDATE	AppPersonsHSAContribution 
	SET		DataChangeDate = getdate()  
	FROM	Inserted i
			INNER JOIN AppPersonsHSAContribution phc
				ON i.PersonsID = phc.PersonsID AND i.ProductsID = phc.ProductsID AND i.CalendarYear = phc.CalendarYear

END
