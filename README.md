AI is fundamentally shifting how we approach data, analytics, data modeling, and data architecture.

We’ve all heard the term "vibe coding" over the last year or two. But lately, I’ve been reading and thinking about a new concept: Vibe Data Modeling.

Yes, vibe data modeling.

Essentially, it means a data architect or modeler can now instantly build a conceptual or logical data model for a data lake, data warehouse, or any database. Because modern AI models already have deep contextual knowledge across standard domain use cases, the starting line has moved. The main job now is simply updating prompts based on your hyper-specific business needs.

To test this out, I ran a raw, specific prompt on Claude - using Sonnet 5 (low):

"You are a data architect/data modeler and are tasked to work on a healthcare project where you are building a data warehouse for your claims data warehouse. The data that tie to the claim are: enrollment data, beneficiary data, authorization data, claim data, provider data, diagnosis codes, hcpcs code, procedure codes, and reference data necessary for billing. Now let’s put together a logical data model that would help me with this—and let's not forget about the SCD—let's use SCD type 2. My data comes from a vendor once a day and let's create an ER diagram and a ddl for a Databricks bronze, silver, gold layer."

The output? It was pretty darn close.  

Here is the Logical Model it created (this is here as is straight from Claude) 

 
Claims DW - Logical Data Model. 
I’m attaching the DDLs here as well. Based on what we can see so far, it was able to successfully generate the Databricks Bronze, Silver, and Gold layer DDLs. This provides a solid foundation that we can build upon and further enhance by tailoring the generated artifacts to specific business needs and customizing them to meet our requirements.



Instead of spending days building this foundational layer from scratch, a data modeler can now generate the framework in a few minutes. From there, you can reverse-engineer those DDLs directly into ERwin or SqlDBM, review it, tweak it, and start maintaining and building upon it. You perfect the model iteratively by providing better prompts. That is the essence of vibe data modeling.

I’ve always maintained that data modelers are absolutely critical for data projects. I am by no means saying the role is going obsolete.

What it does mean is that modelers who leverage AI can massively boost their capacity. On large enterprise projects, a modeler used to be tied down to just a couple of workstreams because getting the model right for the business was so labor-intensive. Now, with AI and vibe modeling, the process is accelerated just like everything else in the AI era. Modelers can scale their expertise across multiple projects simultaneously.

Are you experimenting with AI-driven modeling yet? How is it changing your team's turnaround time? Let's discuss in the comments.
